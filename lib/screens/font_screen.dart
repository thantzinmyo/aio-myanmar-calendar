import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/settings_service.dart';
import '../widgets/app_icon.dart';
import '../widgets/glass_card.dart';

/// Dedicated Font screen (Settings → Font).
///
/// The font-family picker, font-size slider + presets and the live
/// Myanmar preview that used to sit inline in Settings — same controls,
/// same settings calls ([AppSettings.setFontFamily] /
/// [AppSettings.setFontScale]). The AppBar title labels the screen, so
/// the cards carry no repeating section headers.
class FontScreen extends StatelessWidget {
  const FontScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettings>();
    final my = settings.isMyanmar;
    return Scaffold(
      appBar: AppBar(
        leading: const AppBarIcon(),
        title: Text(my ? 'ဖောင့်' : 'Font'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          GlassCard(
            margin: const EdgeInsets.only(bottom: 12),
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(my ? 'မြန်မာဖောင့်' : 'Myanmar font'),
              subtitle: Text(
                my
                    ? 'Padauk — ြ စာလုံးများ မှန်ကန်စွာ ပေါ်သည်'
                    : 'Padauk renders medial-RA correctly',
              ),
              trailing: DropdownButton<String>(
                value: settings.fontFamily,
                items: const [
                  DropdownMenuItem(value: 'Padauk', child: Text('Padauk')),
                  DropdownMenuItem(
                    value: 'Pyidaungsu',
                    child: Text('Pyidaungsu'),
                  ),
                  DropdownMenuItem(
                    value: 'NotoSansMyanmar',
                    child: Text('Noto Sans Myanmar'),
                  ),
                  DropdownMenuItem(value: 'Zawgyi', child: Text('Zawgyi')),
                  DropdownMenuItem(
                    value: 'MyanmarFlower',
                    child: Text('Myanmar Flower'),
                  ),
                  DropdownMenuItem(
                    value: 'MyanmarJasmine',
                    child: Text('Myanmar Jasmine'),
                  ),
                  DropdownMenuItem(
                    value: 'MyanmarSagar',
                    child: Text('Myanmar Sagar'),
                  ),
                  DropdownMenuItem(value: 'System', child: Text('System')),
                ],
                onChanged: (v) => v == null ? null : settings.setFontFamily(v),
              ),
            ),
          ),
          GlassCard(
            margin: const EdgeInsets.only(bottom: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(my ? 'စာလုံးအရွယ်အစား' : 'Font size'),
                  subtitle: Text(
                    my
                        ? 'စာလုံးအကြီး / အသေး စိတ်ကြိုက်ချိန်နိုင်သည် — ${(settings.fontScale * 100).round()}%'
                        : 'Adjust text size to your liking — ${(settings.fontScale * 100).round()}%',
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      const Text('A', style: TextStyle(fontSize: 14)),
                      Expanded(
                        child: Slider(
                          value: settings.fontScale,
                          min: AppSettings.minFontScale,
                          max: AppSettings.maxFontScale,
                          divisions: 9,
                          label: '${(settings.fontScale * 100).round()}%',
                          onChanged: (v) => settings.setFontScale(v),
                        ),
                      ),
                      const Text('A', style: TextStyle(fontSize: 24)),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Wrap(
                    spacing: 8,
                    children: [
                      _fontSizeChip(
                        my,
                        settings,
                        0.9,
                        my ? 'သေး' : 'Small',
                      ),
                      _fontSizeChip(
                        my,
                        settings,
                        1.0,
                        my ? 'ပုံမှန်' : 'Normal',
                      ),
                      _fontSizeChip(
                        my,
                        settings,
                        1.15,
                        my ? 'ကြီး' : 'Large',
                      ),
                      _fontSizeChip(
                        my,
                        settings,
                        1.30,
                        my ? 'အကြီးဆုံး' : 'Extra Large',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: GlassCard(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          my ? 'အစမ်းကြည့်ရန်' : 'Preview',
                          style: TextStyle(
                            fontSize: 12,
                            color: Theme.of(
                              context,
                            ).colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text('ပြင်ဆင်နေပါတယ် | ကြည့်ရှုပါ'),
                        const SizedBox(height: 2),
                        const Text('၁၃၈၈ တန်ဆောင်မုန်း လဆုတ် ၈ ရက်'),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _fontSizeChip(
    bool my,
    AppSettings settings,
    double scale,
    String label,
  ) {
    final selected = (settings.fontScale - scale).abs() < 0.001;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => settings.setFontScale(scale),
    );
  }
}
