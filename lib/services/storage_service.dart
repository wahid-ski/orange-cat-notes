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

  bool get isValid =>
      nickname.trim().isNotEmpty &&
      coupleCode.trim().length >= StorageService.minCodeLength &&
      coupleCode.trim().length <= StorageService.maxCodeLength;
}

class StorageService {
  static const int minCodeLength = 3;
  static const int maxCodeLength = 24;
  static const int maxNicknameLength = 24;

  static const String _keyNickname = 'couple_nickname';
  static const String _keyCode = 'couple_secret_code';
  static const String _keyLastNote = 'last_note';
  static const String _keyLastSender = 'last_sender';
  static const String _keyLastMood = 'last_mood';
  static const String _keyLastUpdatedAt = 'last_updated_at';

  Future<CoupleConfig?> loadCoupleConfig() async {
    final prefs = await SharedPreferences.getInstance();
    final nickname = prefs.getString(_keyNickname)?.trim() ?? '';
    final code = normalizeCode(prefs.getString(_keyCode) ?? '');
    if (nickname.isEmpty || code.length < minCodeLength) {
      return null;
    }
    return CoupleConfig(nickname: nickname, coupleCode: code);
  }

  Future<void> saveCoupleConfig({
    required String nickname,
    required String coupleCode,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final cleanNick = nickname.trim();
    await prefs.setString(
      _keyNickname,
      cleanNick.length > maxNicknameLength
          ? cleanNick.substring(0, maxNicknameLength)
          : cleanNick,
    );
    await prefs.setString(_keyCode, normalizeCode(coupleCode));
  }

  Future<LoveNote?> loadCachedNote() async {
    final prefs = await SharedPreferences.getInstance();
    final note = prefs.getString(_keyLastNote);
    final sender = prefs.getString(_keyLastSender);
    final mood = prefs.getString(_keyLastMood);
    final updatedAtRaw = prefs.getString(_keyLastUpdatedAt);
    if (note == null || sender == null) return null;
    return LoveNote(
      note: note,
      sender: sender,
      mood: CatMood.fromId(mood),
      updatedAt: updatedAtRaw == null
          ? null
          : DateTime.tryParse(updatedAtRaw)?.toLocal(),
    );
  }

  Future<void> cacheNote(LoveNote loveNote) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyLastNote, loveNote.note);
    await prefs.setString(_keyLastSender, loveNote.sender);
    await prefs.setString(_keyLastMood, loveNote.mood.id);
    if (loveNote.updatedAt != null) {
      await prefs.setString(
        _keyLastUpdatedAt,
        loveNote.updatedAt!.toUtc().toIso8601String(),
      );
    }
  }

  static String normalizeCode(String raw) {
    final cleaned = raw
        .trim()
        .toUpperCase()
        .replaceAll(RegExp(r'[^A-Z0-9_-]'), '');
    return cleaned.length > maxCodeLength
        ? cleaned.substring(0, maxCodeLength)
        : cleaned;
  }
}
