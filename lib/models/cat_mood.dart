import 'package:material_ui/material_ui.dart';

enum CatMood {
  love(
    id: 'love',
    label: 'Love',
    emoji: '💖',
    accentColor: Color(0xFFE8345F),
    softBg: Color(0xFFFFE5EC),
  ),
  miss(
    id: 'miss',
    label: 'Miss',
    emoji: '✨',
    accentColor: Color(0xFFD99514),
    softBg: Color(0xFFFFF4D2),
  ),
  hug(
    id: 'hug',
    label: 'Hug',
    emoji: '🤗',
    accentColor: Color(0xFFFF7A3D),
    softBg: Color(0xFFFFE9DC),
  ),
  orange(
    id: 'orange',
    label: 'Orange',
    emoji: '🍊',
    accentColor: Color(0xFFFF7F1F),
    softBg: Color(0xFFFFEAD3),
  ),
  sleep(
    id: 'sleep',
    label: 'Sleep',
    emoji: '💤',
    accentColor: Color(0xFF6B7BC8),
    softBg: Color(0xFFE8ECFC),
  );

  const CatMood({
    required this.id,
    required this.label,
    required this.emoji,
    required this.accentColor,
    required this.softBg,
  });

  final String id;
  final String label;
  final String emoji;
  final Color accentColor;
  final Color softBg;

  static CatMood fromId(String? raw) {
    final normalized = raw?.trim().toLowerCase();
    for (final mood in CatMood.values) {
      if (mood.id == normalized) return mood;
    }
    return CatMood.love;
  }
}
