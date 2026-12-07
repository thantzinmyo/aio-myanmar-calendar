// Launch permission flow (Batch 4, v1.4.1).
//
// Shown on first launch, right after the existing onboarding, and on
// later launches only when a new permission was added since it was
// last shown (see [PermissionService.shouldShowOnboarding]). One card
// per permission with a plain reason and its own grant button showing
// the live state:
//
//   * Notifications — holiday / event reminders (Android 13+ asks at
//     runtime).
//   * Exact alarm — reminders on time; granted only in the system
//     settings page, so its button opens that page and explains why.
//   * Location — GPS auto-detect in the Location picker.
//
// Rules: already-granted permissions are shown as granted and never
// prompted; a denial is accepted gracefully (the Continue button
// always proceeds into the app, never loops the request); a
// permanently-denied permission shows how to enable it in the
// phone's Settings instead of asking again. The flow marks itself
// shown when Continue is tapped, so it never re-appears on every
// launch.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/permission_service.dart';
import '../services/settings_service.dart';
import '../widgets/glass_card.dart';

/// The launch permission screen. [onContinue] always proceeds into
/// the app (it is called after [PermissionService.markOnboardingShown]
/// persists the shown stamp); the launch gate in main.dart passes
/// one that swaps in [MainShell]. When [onContinue] is omitted — the
/// Settings Permissions row pushes this screen — Continue just pops
/// back to Settings. Pass [permissionService] in tests to drive the
/// screen with a fake; otherwise it reads the service from the
/// Provider tree (wired in main.dart).
class PermissionOnboardingScreen extends StatefulWidget {
  const PermissionOnboardingScreen({
    super.key,
    this.permissionService,
    this.onContinue,
  });

  final PermissionService? permissionService;

  final VoidCallback? onContinue;

  @override
  State<PermissionOnboardingScreen> createState() =>
      _PermissionOnboardingScreenState();
}

class _PermissionOnboardingScreenState
    extends State<PermissionOnboardingScreen> {
  late final PermissionService _service;

  /// Live states, loaded once at startup and refreshed after each
  /// grant attempt. Null while the first check is running.
  Map<AppPermission, PermissionState>? _statuses;

  /// Permissions with a request currently in flight (their buttons
  /// are disabled until the platform answers).
  final Set<AppPermission> _busy = <AppPermission>{};

  @override
  void initState() {
    super.initState();
    _service =
        widget.permissionService ?? context.read<PermissionService>();
    _loadStatuses();
  }

  Future<void> _loadStatuses() async {
    final statuses = await _service.checkStatuses();
    if (!mounted) return;
    setState(() => _statuses = statuses);
  }

  Future<void> _request(AppPermission permission) async {
    if (_busy.contains(permission)) return;
    setState(() => _busy.add(permission));
    try {
      await _service.requestPermission(permission);
    } finally {
      if (mounted) setState(() => _busy.remove(permission));
    }
    // Re-read the live states: the grant may have changed them (or
    // the user may have flipped the permission in Settings and come
    // back — exact alarm especially is decided there).
    await _loadStatuses();
  }

  Future<void> _continue() async {
    await _service.markOnboardingShown();
    if (!mounted) return;
    // Launch gate: swap in the home screen. Settings row: this screen
    // was pushed, so just pop back to Settings.
    if (widget.onContinue != null) {
      widget.onContinue!();
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettings>();
    final my = settings.isMyanmar;
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text(my ? 'ခွင့်ပြုချက်များ' : 'Permissions'),
      ),
      body: _statuses == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  my
                      ? 'သတိပေးချက်တွေ အချိန်မှန် ရဖို့နဲ့ တည်နေရာကို အလိုအလျောက် ရှာပေးဖို့ အောက်ပါ ခွင့်ပြုချက်တွေ လိုပါတယ်။ တစ်ခုမှ မပေးလည်း App ကို ဆက်သုံးလို့ ရပါတယ်။'
                      : 'These permissions let reminders arrive on time and detect your location automatically. You can still use the app without granting any of them.',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 16),
                _permissionCard(
                  permission: AppPermission.notifications,
                  icon: Icons.notifications,
                  title: my ? 'အကြောင်းကြားစာများ' : 'Notifications',
                  reason: my
                      ? 'ပိတ်ရက်၊ ဥပုသ်နေ့နဲ့ လပြည့်နေ့ သတိပေးချက်တွေ ပို့ဖို့ပါ။ Android 13+ မှာ ဒီခွင့်ပြုချက်ကို ဖုန်းက တောင်းပါတယ်။'
                      : 'For holiday, Sabbath and full-moon reminders. Android 13 and above asks for this permission at runtime.',
                  my: my,
                ),
                _permissionCard(
                  permission: AppPermission.exactAlarm,
                  icon: Icons.alarm,
                  title: my ? 'တိကျတဲ့ နှိုးစက်' : 'Exact alarm',
                  reason: my
                      ? 'သတိပေးချက်တွေ အချိန်မှန် ထွက်ဖို့ပါ။ ဒါကို App ထဲကနေ တိုက်ရိုက် ခွင့်မပြုနိုင်ပါဘူး — ဖုန်း Settings ထဲက စာမျက်နှာမှာ ဖွင့်ပေးရပါတယ်။'
                      : 'So reminders fire exactly on time. The app cannot grant this itself — it must be switched on in the phone Settings page.',
                  my: my,
                ),
                _permissionCard(
                  permission: AppPermission.location,
                  icon: Icons.location_on,
                  title: my ? 'တည်နေရာ' : 'Location',
                  reason: my
                      ? 'တည်နေရာ ရွေးတဲ့အခါ GPS နဲ့ ကိုယ့်မြို့ကို အလိုအလျောက် ရှာပေးဖို့ပါ။'
                      : 'To auto-detect your town by GPS when you pick a location.',
                  my: my,
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    key: const Key('permission_continue'),
                    onPressed: _continue,
                    child: Text(
                      my ? 'ဆက်သွားမည်' : 'Continue',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _permissionCard({
    required AppPermission permission,
    required IconData icon,
    required String title,
    required String reason,
    required bool my,
  }) {
    final state = _statuses![permission]!;
    final busy = _busy.contains(permission);
    return GlassCard(
      key: Key('permission_card_${permission.name}'),
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: Theme.of(context).colorScheme.secondary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              _stateChip(state, my),
            ],
          ),
          const SizedBox(height: 8),
          Text(reason, style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 12),
          if (state == PermissionState.granted)
            // Granted: shown as granted, no prompt — silently done.
            const SizedBox.shrink()
          else if (state == PermissionState.permanentlyDenied)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  my
                      ? 'ဖုန်း Settings ထဲမှာ Apps ကို ဖွင့်ပြီး AIO Myanmar Calendar ရဲ့ Permissions ထဲမှာ ဖွင့်ပေးပါ။'
                      : 'Enable it in the phone Settings, under Apps, AIO Myanmar Calendar, Permissions.',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  key: Key('permission_settings_${permission.name}'),
                  onPressed: () => _service.openAppSettings(),
                  child: Text(
                    my ? 'Settings ဖွင့်မည်' : 'Open Settings',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            )
          else
            FilledButton(
              key: Key('permission_grant_${permission.name}'),
              onPressed: busy ? null : () => _request(permission),
              child: Text(
                permission == AppPermission.exactAlarm
                    ? (my ? 'စနစ် Settings ဖွင့်မည်' : 'Open system settings')
                    : (my ? 'ခွင့်ပြုမည်' : 'Allow'),
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
        ],
      ),
    );
  }

  Widget _stateChip(PermissionState state, bool my) {
    final label = switch (state) {
      PermissionState.granted => my ? 'ခွင့်ပြုပြီးသား' : 'Granted',
      PermissionState.denied => my ? 'ငြင်းပယ်ထားသည်' : 'Denied',
      PermissionState.permanentlyDenied =>
        my ? 'ပိတ်ထားသည်' : 'Blocked',
      PermissionState.notAsked => my ? 'မတောင်းရသေးပါ' : 'Not asked yet',
    };
    final color = switch (state) {
      PermissionState.granted => Colors.green,
      PermissionState.permanentlyDenied => Colors.red,
      _ => Theme.of(context).colorScheme.secondary,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Text(
        label,
        style: TextStyle(color: color, fontWeight: FontWeight.w800),
      ),
    );
  }
}
