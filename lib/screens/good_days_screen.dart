import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/good_days_service.dart';
import '../services/settings_service.dart';
import '../themes/app_themes.dart';
import '../widgets/glass_card.dart';
import 'day_detail_screen.dart';

/// Good days: ရက်ရာဇာ days without ပြဿဒါး in the coming 30 days.
/// Tap a day to open its Day Detail.
class GoodDaysScreen extends StatelessWidget {
  const GoodDaysScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettings>();
    final theme = themeById(settings.themeId);
    final my = settings.isMyanmar;
    final good = goodDaysInRange(DateTime.now(), 30);
    return Scaffold(
      appBar: AppBar(title: Text(my ? 'ရက်ကောင်းများ' : 'Good days')),
      body: good.isEmpty
          ? GlassEmptyState(icon: Icons.star, text: my ? 'လာမည့် ရက် ၃၀ တွင် ရက်ကောင်း မရှိပါ' : 'No good days in the next 30 days')
          : ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: good.length,
              itemBuilder: (_, i) {
                final g = good[i];
                return GlassCard(
                  margin: const EdgeInsets.symmetric(vertical: 4),
                  padding: EdgeInsets.zero,
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: theme.accent,
                      child: Icon(Icons.star, color: textOn(theme.accent)),
                    ),
                    title: Text(
                      g.day.formattedMyanmar.isNotEmpty
                          ? g.day.formattedMyanmar
                          : '${g.day.myanmarYear} ${g.day.myanmarMonth} ${g.day.myanmarDay}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      '${g.date.day}/${g.date.month}/${g.date.year} — ${my ? g.reasonMy : g.reasonEn}',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: theme.onSurface.withValues(alpha: 0.85),
                      ),
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => DayDetailScreen(date: g.date),
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}
