import 'package:flutter/material.dart';

/// Small shared app icon for the top AppBar of the MainShell tab screens
/// (Home, Holidays, Events, Studio, Converter, Settings).
///
/// The app icon is the launcher icon; a calendar glyph is the fallback
/// when the asset cannot be loaded (e.g. in widget tests).
class AppBarIcon extends StatelessWidget {
  const AppBarIcon({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 12),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Image.asset(
          'assets/icon/icon-1024.png',
          width: 36,
          height: 36,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primary,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.calendar_month, size: 22),
          ),
        ),
      ),
    );
  }
}
