import 'package:flutter/material.dart';

import 'models.dart';

/// Brand colours, matching the landing page and business case.
class KK {
  static const teal = Color(0xFF00695F);
  static const deep = Color(0xFF004D45);
  static const mint = Color(0xFFD7EDEA);
  static const gold = Color(0xFFF2D675);
  static const ink = Color(0xFF14201E);
  static const soft = Color(0xFF4B5A57);
  static const panel = Color(0xFFF3F7F6);
  static const owed = Color(0xFF00796B); // someone owes you
  static const owe = Color(0xFFB4532A); // you owe someone
}

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: KK.teal,
    primary: KK.teal,
    secondary: KK.gold,
    surface: Colors.white,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: Colors.white,
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.white,
      foregroundColor: KK.ink,
      elevation: 0,
      scrolledUnderElevation: 1,
      titleTextStyle: TextStyle(color: KK.ink, fontSize: 20, fontWeight: FontWeight.w800),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: KK.teal,
      foregroundColor: Colors.white,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 48),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 48),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      filled: true,
      fillColor: KK.panel,
    ),
    cardTheme: CardThemeData(
      color: KK.panel,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    ),
  );
}

IconData groupIcon(GroupKind kind) => switch (kind) {
      GroupKind.house => Icons.house_rounded,
      GroupKind.trip => Icons.luggage_rounded,
      GroupKind.club => Icons.groups_rounded,
    };

IconData categoryIcon(String category) => switch (category) {
      'Rent' => Icons.key_rounded,
      'Utilities' => Icons.bolt_rounded,
      'Wi-Fi' => Icons.wifi_rounded,
      'Groceries' => Icons.shopping_basket_rounded,
      'Food' => Icons.restaurant_rounded,
      'Transport' => Icons.local_gas_station_rounded,
      'Accommodation' => Icons.hotel_rounded,
      'Activities' => Icons.sailing_rounded,
      'Event' => Icons.celebration_rounded,
      _ => Icons.receipt_long_rounded,
    };

/// Small yellow "PREMIUM" chip, as used in the value proposition canvases.
class PremiumBadge extends StatelessWidget {
  const PremiumBadge({super.key});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
        decoration: BoxDecoration(color: KK.gold, borderRadius: BorderRadius.circular(999)),
        child: const Text(
          'PREMIUM',
          style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: Color(0xFF2B2200), letterSpacing: .5),
        ),
      );
}

class Avatar extends StatelessWidget {
  const Avatar({super.key, required this.name, this.isMe = false, this.radius = 18});
  final String name;
  final bool isMe;
  final double radius;

  static const _palette = [Color(0xFF00695F), Color(0xFF1F3B8C), Color(0xFF8C5A00), Color(0xFF7A2E5C), Color(0xFF2E6B2E)];

  @override
  Widget build(BuildContext context) {
    final color = isMe ? KK.gold : _palette[name.hashCode.abs() % _palette.length];
    return CircleAvatar(
      radius: radius,
      backgroundColor: color,
      child: Text(
        name.isEmpty ? '?' : name.characters.first.toUpperCase(),
        style: TextStyle(
          color: isMe ? const Color(0xFF2B2200) : Colors.white,
          fontWeight: FontWeight.w800,
          fontSize: radius * .85,
        ),
      ),
    );
  }
}
