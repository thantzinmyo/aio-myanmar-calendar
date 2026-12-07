// Location picker — Settings → Location.
//
// The user picks their town, grouped by state / region, with a
// search box and an optional GPS auto-detect. The choice is stored
// in AppSettings.locationId and shown on the Settings row.
//
// Nothing here uploads anything: GPS is used only on-device to find
// the nearest town, and manual picking works with GPS off or denied.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/myanmar_locations.dart';
import '../services/location_service.dart';
import '../services/settings_service.dart';
import '../widgets/glass_card.dart';
import '../widgets/section_icon.dart';

/// Pick a town. [locationProvider] is injected by tests so the
/// auto-detect button can be driven without a real GPS fix; the app
/// passes nothing and gets the real geolocator provider.
class LocationScreen extends StatefulWidget {
  const LocationScreen({super.key, this.locationProvider});

  final LocationProvider? locationProvider;

  @override
  State<LocationScreen> createState() => _LocationScreenState();
}

class _LocationScreenState extends State<LocationScreen> {
  String _query = '';
  bool _detecting = false;

  /// The list filtered by the search box (Myanmar or English name),
  /// still grouped by state / region in the data file's order.
  List<({String stateMy, String stateEn, List<MyanmarLocation> towns})>
  _grouped() {
    final q = _query.trim().toLowerCase();
    final matches = q.isEmpty
        ? myanmarLocations
        : myanmarLocations
              .where(
                (loc) =>
                    loc.nameMy.contains(_query.trim()) ||
                    loc.nameEn.toLowerCase().contains(q),
              )
              .toList();
    final groups = <({String stateMy, String stateEn, List<MyanmarLocation> towns})>[];
    for (final loc in matches) {
      final last = groups.isEmpty ? null : groups.last;
      if (last != null && last.stateEn == loc.stateEn) {
        last.towns.add(loc);
      } else {
        groups.add(
          (stateMy: loc.stateMy, stateEn: loc.stateEn, towns: [loc]),
        );
      }
    }
    return groups;
  }

  Future<void> _pick(MyanmarLocation loc) async {
    final settings = context.read<AppSettings>();
    await settings.setLocationId(loc.id);
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  Future<void> _autoDetect() async {
    if (_detecting) return;
    setState(() => _detecting = true);
    final settings = context.read<AppSettings>();
    final my = settings.isMyanmar;
    final result = await LocationDetector(
      provider: widget.locationProvider ?? const GeolocatorLocationProvider(),
    ).detect();
    if (!mounted) return;
    setState(() => _detecting = false);
    switch (result) {
      case LocationFound(:final location):
        await settings.setLocationId(location.id);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              my
                  ? '${location.nameMy} ကို ရွေးလိုက်ပါပြီ'
                  : 'Picked ${location.nameEn}',
            ),
          ),
        );
        Navigator.of(context).pop();
      case LocationServiceDisabled():
        _snack(
          my
              ? 'GPS ဖွင့်ထားခြင်း မရှိပါ — ဖုန်း Settings ထဲမှာ Location ကို ဖွင့်ပြီး ထပ်ကြိုးစားပါ၊ ဒါမှမဟုတ် အောက်က စာရင်းထဲက ကိုယ်တိုင် ရွေးပါ'
              : 'Location is switched off — turn it on in the phone Settings and try again, or pick your town from the list below',
        );
      case LocationPermissionDenied():
        _snack(
          my
              ? 'Location ခွင့်ပြုချက် မပေးထားပါ — ထပ်ကြိုးစားပြီး ခွင့်ပြုပေးပါ၊ ဒါမှမဟုတ် အောက်က စာရင်းထဲက ကိုယ်တိုင် ရွေးပါ'
              : 'Location permission was not granted — try again and allow it, or pick your town from the list below',
        );
      case LocationPermissionDeniedForever():
        _snack(
          my
              ? 'Location ခွင့်ပြုချက် အမြဲတမ်း ပိတ်ထားသည် — ဖုန်း Settings → Apps → AIO Myanmar Calendar → Permissions ထဲမှာ ဖွင့်ပေးပါ၊ ဒါမှမဟုတ် အောက်က စာရင်းထဲက ကိုယ်တိုင် ရွေးပါ'
              : 'Location permission is permanently denied — turn it on in the phone Settings → Apps → AIO Myanmar Calendar → Permissions, or pick your town from the list below',
        );
      case LocationDetectError():
        _snack(
          my
              ? 'GPS နဲ့ ရှာ၍ မရပါ — အင်တာနက် / GPS အချက်ပြ ကောင်းတဲ့နေရာမှာ ထပ်ကြိုးစားပါ၊ ဒါမှမဟုတ် အောက်က စာရင်းထဲက ကိုယ်တိုင် ရွေးပါ'
              : 'Could not find your location with GPS — try again somewhere with a clear sky view, or pick your town from the list below',
        );
    }
  }

  void _snack(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettings>();
    final theme = settings.currentTheme;
    final my = settings.isMyanmar;
    final groups = _grouped();
    final currentId = settings.locationId;

    return Scaffold(
      appBar: AppBar(
        title: Text(my ? 'တည်နေရာ ရွေးပါ' : 'Choose location'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
            child: GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _detecting ? null : _autoDetect,
                      icon: _detecting
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.my_location),
                      label: Text(
                        my
                            ? 'GPS နဲ့ အလိုအလျောက် ရှာပါ'
                            : 'Find automatically with GPS',
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    my
                        ? 'သင့်မြို့ကို ရွေးဖို့အတွက်သာ အသုံးပြုသည် — တည်နေရာ အချက်အလက်ကို ဘယ်ကိုမှ တင်ပို့ခြင်း မရှိပါ။'
                        : 'Used only to pick your town — your location is never uploaded anywhere.',
                    style: TextStyle(
                      fontSize: 13,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
            child: TextField(
              decoration: InputDecoration(
                hintText: my ? 'မြို့နာမည် ရှာပါ…' : 'Search towns…',
                prefixIcon: const Icon(Icons.search),
                border: const OutlineInputBorder(),
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
          ),
          const SizedBox(height: 4),
          Expanded(
            child: groups.isEmpty
                ? Center(
                    child: Text(
                      my
                          ? '“$_query” နဲ့ ကိုက်ညီတဲ့ မြို့ မရှိပါ'
                          : 'No town matches "$_query"',
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: groups.fold<int>(
                      0,
                      (sum, g) => sum + 1 + g.towns.length,
                    ),
                    itemBuilder: (context, index) {
                      // Walk the groups to find which header / row this
                      // flat index belongs to.
                      var i = index;
                      for (final group in groups) {
                        if (i == 0) {
                          return _header(
                            my ? group.stateMy : group.stateEn,
                          );
                        }
                        i -= 1;
                        if (i < group.towns.length) {
                          final loc = group.towns[i];
                          final selected = loc.id == currentId;
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: SectionIcon(
                              color: selected
                                  ? theme.todayColor
                                  : theme.primary,
                              icon: Icons.location_on,
                              size: 40,
                              iconSize: 22,
                            ),
                            title: Text(my ? loc.nameMy : loc.nameEn),
                            subtitle: Text(
                              my ? loc.stateMy : loc.stateEn,
                            ),
                            trailing: selected
                                ? Icon(
                                    Icons.check_circle,
                                    color: theme.todayColor,
                                  )
                                : null,
                            onTap: () => _pick(loc),
                          );
                        }
                        i -= group.towns.length;
                      }
                      return const SizedBox.shrink();
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _header(String title) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 10),
    child: Text(
      title,
      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
    ),
  );
}
