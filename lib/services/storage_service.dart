import 'package:shared_preferences/shared_preferences.dart';

import '../models/cat_mood.dart';
import '../models/love_note.dart';

class CoupleConfig {
  const CoupleConfig({
    required this.nickname,
    required this.coupleCode,
  });

  final String nickname;
  final String coupleCode;

  bool get isValid => nickname.trim().isNotEmpty && coupleCode.trim().isNotEmpty;
}

class StorageService {
  static const String _keyNickname = 'couple_nickname';
  static const String _keyCode = 'couple_secret_code';
  static const String _keyLastNote = 'last_note';
  static const String _keyLastSender = 'last_sender';
  static const String _keyLastMood = 'last_mood';

  Future<CoupleConfig?> loadCoupleConfig() async {
    final prefs = await SharedPreferences.getInstance();
    final nickname = prefs.getString(_keyNickname)?.trim() ?? '';
    final code = prefs.getString(_keyCode)?.trim() ?? '';
    if (nickname.isEmpty || code.isEmpty) {
      return null;
    }
    return CoupleConfig(nickname: nickname, coupleCode: code);
  }

  Future<void> saveCoupleConfig({
    required String nickname,
    required String coupleCode,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyNickname, nickname.trim());
    await prefs.setString(_keyCode, normalizeCode(coupleCode));
  }

  Future<LoveNote?> loadCachedNote() async {
    final prefs = await SharedPreferences.getInstance();
    final note = prefs.getString(_keyLastNote);
    final sender = prefs.getString(_keyLastSender);
    final mood = prefs.getString(_keyLastMood);
    if (note == null || sender == null) return null;
    return LoveNote(
      note: note,
      sender: sender,
      mood: CatMood.fromId(mood),
    );
  }

  Future<void> cacheNote(LoveNote loveNote) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyLastNote, loveNote.note);
    await prefs.setString(_keyLastSender, loveNote.sender);
    await prefs.setString(_keyLastMood, loveNote.mood.id);
  }

  static String normalizeCode(String raw) {
    return raw
        .trim()
        .toUpperCase()
        .replaceAll(RegExp(r'[^A-Z0-9_-]'), '');
  }
}
