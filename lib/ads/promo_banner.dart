import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/settings_service.dart';
import '../themes/app_themes.dart';
import '../widgets/glass_card.dart';
import 'promo_service.dart';

/// Slim in-house promo banner. Sits above the bottom navigation bar on
/// Home (and Holidays), never covers calendar dates, never an interstitial
/// or pop-up. Rotates promos every 30 seconds, with dots and a
/// dismiss-for-this-session button. Colours follow the active theme.
class PromoBanner extends StatefulWidget {
  /// Optional promos for tests / previews. When null, loads via PromoService.
  final List<Promo>? promos;

  const PromoBanner({super.key, this.promos});

  @override
  State<PromoBanner> createState() => _PromoBannerState();
}

class _PromoBannerState extends State<PromoBanner> {
  List<Promo> _promos = [];
  int _index = 0;
  bool _dismissed = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    if (widget.promos != null) {
      _promos = widget.promos!;
      _startRotation();
    } else {
      PromoService.load().then((list) {
        if (!mounted) return;
        setState(() => _promos = list);
        _startRotation();
      });
    }
  }

  void _startRotation() {
    _timer?.cancel();
    if (_promos.length < 2) return;
    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (!mounted) return;
      setState(() => _index = (_index + 1) % _promos.length);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_dismissed || _promos.isEmpty) return const SizedBox.shrink();
    final settings = context.watch<AppSettings>();
    final theme = themeById(settings.themeId);
    final promo = _promos[_index % _promos.length];
    final my = settings.isMyanmar;
    return GlassCard(
      margin: const EdgeInsets.fromLTRB(12, 6, 12, 6),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      borderRadius: 16,
      borderColor: theme.accent,
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: theme.accent,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              'AIO',
              style: TextStyle(
                color: textOn(theme.accent),
                fontSize: 10,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: InkWell(
              onTap: () async {
                final uri = Uri.parse(promo.url);
                await launchUrl(uri, mode: LaunchMode.externalApplication);
              },
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    my ? promo.titleMy : promo.titleEn,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: theme.onSurface,
                      fontSize: 13,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    promo.subtitleMy,
                    // Contrast pass: subtitle was onSurface at 0.7 —
                    // grey on glass. 0.85 + w600 keeps it readable.
                    style: TextStyle(
                      color: theme.onSurface.withValues(alpha: 0.85),
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ),
          if (_promos.length > 1)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(_promos.length, (i) {
                return Container(
                  width: 6,
                  height: 6,
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: i == _index
                        ? theme.accent
                        : theme.onSurface.withValues(alpha: 0.6),
                  ),
                );
              }),
            ),
          IconButton(
            icon: Icon(Icons.close, size: 18, color: theme.onSurface),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
            tooltip: my ? 'ပိတ်မည်' : 'Dismiss',
            onPressed: () => setState(() => _dismissed = true),
          ),
        ],
      ),
    );
  }
}
