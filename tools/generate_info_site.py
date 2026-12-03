#!/usr/bin/env python3
"""Generate the AIO Myanmar Calendar info site (docs/index.html).

The checked-in docs/index.html is a TEMPLATE carrying three tokens:
    {{APP_VERSION}}   e.g. 1.1.2          (from pubspec.yaml, +build stripped)
    {{APK_SIZE}}      e.g. ~63 MB         (from the GitHub release asset)
    {{CHANGELOG_HTML}}                    (built from docs/changelog.json)

This script fills the tokens and writes the finished page back over
docs/index.html IN PLACE. It runs inside the Deploy Pages workflow
(.github/workflows/pages.yml) on every push to docs/** and on every
published release — nothing is committed back, the generated page is
only the Pages artifact for that deploy.

Release data comes from the GitHub API:
  - exact tag   releases/tags/v{version}   (or --tag)
  - fallback    releases/latest            (when the exact release is
                                            not published yet — the docs
                                            push happens before the
                                            release in the combined
                                            release flow; the
                                            release-published trigger
                                            re-runs minutes later with
                                            the exact data)

The script FAILS loudly (non-zero exit, clear message) when a token
is missing from the template, a token is left unfilled in the output,
or the changelog data is malformed — it never emits a half-generated
page. It works locally with no token (unauthenticated GitHub API,
60 requests/hour) and uses GITHUB_TOKEN from the environment when
present.

Usage:
    python3 tools/generate_info_site.py [--tag v1.1.2] [--output out.html]
"""

import argparse
import html
import json
import os
import re
import sys
import urllib.error
import urllib.request
from datetime import datetime

REPO = "thantzinmyo/aio-myanmar-calendar"
API_BASE = "https://api.github.com/repos/" + REPO
APK_ASSET_NAME = "app-release.apk"
TOKENS = ("{{APP_VERSION}}", "{{APK_SIZE}}", "{{CHANGELOG_HTML}}")


def fail(message):
    print("generate_info_site: ERROR: " + message, file=sys.stderr)
    sys.exit(1)


def repo_root():
    return os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def read_version(root):
    """App version from pubspec.yaml, build suffix stripped (1.1.2+4 -> 1.1.2)."""
    path = os.path.join(root, "pubspec.yaml")
    try:
        with open(path, encoding="utf-8") as f:
            text = f.read()
    except OSError as exc:
        fail("cannot read pubspec.yaml: " + str(exc))
    match = re.search(r"^version:\s*([0-9]+\.[0-9]+\.[0-9]+)", text, re.MULTILINE)
    if not match:
        fail("no 'version: X.Y.Z' line found in pubspec.yaml")
    return match.group(1)


def load_changelog(root, version):
    """docs/changelog.json — list, newest first, {version, date, points[]}."""
    path = os.path.join(root, "docs", "changelog.json")
    try:
        with open(path, encoding="utf-8") as f:
            data = json.load(f)
    except OSError as exc:
        fail("cannot read docs/changelog.json: " + str(exc))
    except json.JSONDecodeError as exc:
        fail("docs/changelog.json is not valid JSON: " + str(exc))
    if not isinstance(data, list) or not data:
        fail("docs/changelog.json must be a non-empty JSON list")
    for i, entry in enumerate(data):
        if not isinstance(entry, dict):
            fail("changelog entry #%d is not an object" % i)
        for key in ("version", "date", "points"):
            if key not in entry:
                fail("changelog entry #%d is missing %r" % (i, key))
        if not isinstance(entry["version"], str) or not entry["version"].strip():
            fail("changelog entry #%d has an empty version" % i)
        if not isinstance(entry["date"], str) or not entry["date"].strip():
            fail("changelog entry #%d has an empty date" % i)
        if not isinstance(entry["points"], list) or not entry["points"]:
            fail("changelog entry #%d has no points" % i)
        for j, point in enumerate(entry["points"]):
            if not isinstance(point, str) or not point.strip():
                fail("changelog entry #%d point #%d is empty" % (i, j))
    if data[0]["version"].strip() != version:
        fail(
            "newest changelog entry is v%s but pubspec.yaml says "
            "v%s — add the new release to docs/changelog.json "
            "first" % (data[0]["version"].strip(), version)
        )
    return data


def github_get(url):
    """GET a GitHub API URL. Returns the parsed JSON, or None on 404."""
    token = os.environ.get("GITHUB_TOKEN", "").strip()
    request = urllib.request.Request(
        url,
        headers={
            "User-Agent": "aio-myanmar-calendar-info-site-generator",
            "Accept": "application/vnd.github+json",
        },
    )
    if token:
        request.add_header("Authorization", "Bearer " + token)
    try:
        with urllib.request.urlopen(request, timeout=30) as response:
            return json.load(response)
    except urllib.error.HTTPError as exc:
        if exc.code == 404:
            return None
        fail("GitHub API %s -> HTTP %d" % (url, exc.code))
    except urllib.error.URLError as exc:
        fail("GitHub API request failed: " + str(exc.reason))


def fetch_release(tag):
    """Release JSON for a tag, or None when no such release exists."""
    return github_get(API_BASE + "/releases/tags/" + tag)


def format_size(size_bytes):
    """Asset size in bytes -> '~63 MB' (nearest MB)."""
    return "~%d MB" % round(size_bytes / (1024 * 1024))


def format_date(iso_date):
    """GitHub published_at ('2026-12-03T11:31:00Z') -> '3 December 2026'."""
    try:
        parsed = datetime.fromisoformat(iso_date.replace("Z", "+00:00"))
    except ValueError:
        fail("cannot parse release published_at: %r" % iso_date)
    return "%d %s %d" % (parsed.day, parsed.strftime("%B"), parsed.year)


def release_size_and_date(release, tag):
    """(size string, date string) from a release JSON, or fail."""
    if release is None:
        return None, None
    assets = release.get("assets") or []
    apk = None
    for asset in assets:
        if asset.get("name") == APK_ASSET_NAME:
            apk = asset
            break
    if apk is None:
        fail("release %s has no %s asset" % (tag, APK_ASSET_NAME))
    if not isinstance(apk.get("size"), int):
        fail("release %s asset %s has no size" % (tag, APK_ASSET_NAME))
    published_at = release.get("published_at")
    if not published_at:
        fail("release %s has no published_at" % tag)
    return format_size(apk["size"]), format_date(published_at)


def build_changelog_html(entries, newest_date):
    """One <div class="glass ver"> block per entry, newest first.

    The newest entry takes the release published date; older entries
    keep their date from changelog.json. The Latest badge is only on
    the first entry.
    """
    blocks = []
    for i, entry in enumerate(entries):
        version = html.escape(entry["version"].strip())
        date = newest_date if i == 0 else html.escape(entry["date"].strip())
        badge = ' <span class="badge">Latest</span>' if i == 0 else ""
        lines = ['  <div class="glass ver">']
        lines.append("    <h3>v%s%s</h3>" % (version, badge))
        lines.append('    <p class="date">%s</p>' % date)
        lines.append("    <ul>")
        for point in entry["points"]:
            lines.append("      <li>%s</li>" % html.escape(point.strip()))
        lines.append("    </ul>")
        lines.append("  </div>")
        blocks.append("\n".join(lines))
    return "\n".join(blocks)


def main():
    parser = argparse.ArgumentParser(
        description="Generate docs/index.html from its template tokens."
    )
    parser.add_argument(
        "--tag",
        default=None,
        help="release tag to read size/date from (default: v<version>)",
    )
    parser.add_argument(
        "--output",
        default=None,
        help="write the generated page here instead of docs/index.html",
    )
    args = parser.parse_args()

    root = repo_root()
    template_path = os.path.join(root, "docs", "index.html")
    output_path = args.output or template_path

    version = read_version(root)
    entries = load_changelog(root, version)

    tag = args.tag or ("v" + version)
    release = fetch_release(tag)
    if release is None:
        print(
            "generate_info_site: WARNING: release %s not found "
            "(404) — falling back to releases/latest; the "
            "release-published run will regenerate with the exact "
            "data." % tag
        )
        release = github_get(API_BASE + "/releases/latest")
        if release is None:
            fail("no releases found at all (releases/latest 404)")
        tag = release.get("tag_name", "latest")

    apk_size, release_date = release_size_and_date(release, tag)
    changelog_html = build_changelog_html(entries, release_date)

    try:
        with open(template_path, encoding="utf-8") as f:
            template = f.read()
    except OSError as exc:
        fail("cannot read docs/index.html: " + str(exc))

    for token in TOKENS:
        if token not in template:
            fail("token %s is missing from docs/index.html" % token)

    page = template
    page = page.replace("{{APP_VERSION}}", version)
    page = page.replace("{{APK_SIZE}}", apk_size)
    page = page.replace("{{CHANGELOG_HTML}}", changelog_html)

    leftover = re.search(r"\{\{[^}]*\}\}", page)
    if leftover:
        fail("unfilled token left in output: %s" % leftover.group(0))

    try:
        with open(output_path, "w", encoding="utf-8") as f:
            f.write(page)
    except OSError as exc:
        fail("cannot write %s: %s" % (output_path, exc))

    print(
        "generate_info_site: wrote %s (version %s, APK %s, "
        "release %s, changelog %d entries)"
        % (output_path, version, apk_size, tag, len(entries))
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
