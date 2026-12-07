/// Saved Studio projects: local persistence (SharedPreferences) and
/// import from a project file (.json). Projects are the wizard's
/// output — one preset plus its calendar/theme/format choices.
library;

import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../studio/studio_project.dart';

class StudioProjectException implements Exception {
  final String message;
  const StudioProjectException(this.message);
  @override
  String toString() => 'StudioProjectException: $message';
}

class StudioProjectService {
  static const String _kKey = 'studio_projects';

  const StudioProjectService();

  /// All saved projects, newest first. Corrupt entries are skipped
  /// (a bad row must never take the whole list down).
  Future<List<StudioProject>> loadAll() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kKey);
    if (raw == null || raw.isEmpty) return <StudioProject>[];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return <StudioProject>[];
      final projects = <StudioProject>[];
      for (final entry in decoded) {
        if (entry is Map<String, dynamic>) {
          try {
            projects.add(StudioProject.fromJson(entry));
          } catch (_) {
            // Skip one bad row, keep the rest.
          }
        }
      }
      projects.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      return projects;
    } catch (_) {
      return <StudioProject>[];
    }
  }

  Future<void> _saveAll(List<StudioProject> projects) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _kKey,
      jsonEncode(projects.map((p) => p.toJson()).toList()),
    );
  }

  /// Insert or replace [project] by id, newest first.
  Future<void> save(StudioProject project) async {
    final projects = await loadAll();
    final index = projects.indexWhere((p) => p.id == project.id);
    if (index >= 0) {
      projects[index] = project;
    } else {
      projects.insert(0, project);
    }
    await _saveAll(projects);
  }

  /// Delete the project with [id] (no-op when missing).
  Future<void> delete(String id) async {
    final projects = await loadAll();
    projects.removeWhere((p) => p.id == id);
    await _saveAll(projects);
  }

  /// Opens the file picker for a .json project file and saves it.
  /// Returns null when the user cancels. Throws
  /// [StudioProjectException] when the picked file is not a valid
  /// Studio project. The imported project keeps its own id — a file
  /// re-imported twice replaces itself instead of duplicating.
  Future<StudioProject?> importFromFile() async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['json'],
    );
    if (files.isEmpty) return null;
    final picked = files.first;
    final String raw;
    try {
      raw = utf8.decode(await picked.readAsBytes());
    } catch (_) {
      throw const StudioProjectException(
        'ဖိုင်ကို ဖတ်၍ မရပါ။ ထပ်ကြိုးစားကြည့်ပါ။',
      );
    }
    final StudioProject project;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('not an object');
      }
      project = StudioProject.fromJson(decoded);
    } catch (_) {
      throw const StudioProjectException(
        'ဒီဖိုင်က Studio project ဖိုင် မဟုတ်ပါ။',
      );
    }
    if (project.id.isEmpty) {
      throw const StudioProjectException(
        'ဒီဖိုင်က Studio project ဖိုင် မဟုတ်ပါ။',
      );
    }
    await save(project);
    return project;
  }

  /// Serialises [project] for sharing / saving elsewhere.
  String toJsonString(StudioProject project) => jsonEncode(project.toJson());

  /// A fresh project id (microseconds — unique for local use).
  static String newId() =>
      DateTime.now().microsecondsSinceEpoch.toString();
}
