import 'cat_mood.dart';

class LoveNote {
  const LoveNote({
    required this.note,
    required this.sender,
    required this.mood,
    this.updatedAt,
  });

  static const int maxNoteLength = 64;
  static const int maxSenderLength = 24;

  static const LoveNote placeholder = LoveNote(
    note: 'Orange you glad we met? 🍊',
    sender: 'Orange Cat',
    mood: CatMood.orange,
  );

  final String note;
  final String sender;
  final CatMood mood;
  final DateTime? updatedAt;

  LoveNote copyWith({
    String? note,
    String? sender,
    CatMood? mood,
    DateTime? updatedAt,
  }) {
    return LoveNote(
      note: note ?? this.note,
      sender: sender ?? this.sender,
      mood: mood ?? this.mood,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  factory LoveNote.fromMap(Map<String, dynamic> data) {
    final rawNote = (data['note'] as String?)?.trim() ?? '';
    final rawSender = (data['sender'] as String?)?.trim() ?? '';
    final rawMood = data['mood'] as String?;
    final rawUpdated = data['updated_at'] ?? data['updatedAt'];

    DateTime? parsedDate;
    if (rawUpdated is DateTime) {
      parsedDate = rawUpdated.toLocal();
    } else if (rawUpdated is String) {
      parsedDate = DateTime.tryParse(rawUpdated)?.toLocal();
    } else if (rawUpdated is int) {
      parsedDate =
          DateTime.fromMillisecondsSinceEpoch(rawUpdated, isUtc: true)
              .toLocal();
    }

    return LoveNote(
      note: rawNote.isEmpty ? placeholder.note : rawNote,
      sender: rawSender.isEmpty ? placeholder.sender : rawSender,
      mood: CatMood.fromId(rawMood),
      updatedAt: parsedDate,
    );
  }

  Map<String, dynamic> toSupabaseMap(String coupleCode) {
    final trimmedNote = note.trim();
    final trimmedSender = sender.trim();
    return {
      'code': coupleCode,
      'note': trimmedNote.length > maxNoteLength
          ? trimmedNote.substring(0, maxNoteLength)
          : trimmedNote,
      'sender': trimmedSender.length > maxSenderLength
          ? trimmedSender.substring(0, maxSenderLength)
          : trimmedSender,
      'mood': mood.id,
      'updated_at': (updatedAt ?? DateTime.now()).toUtc().toIso8601String(),
    };
  }

  String formatRelativeTime({DateTime? now}) {
    final timestamp = updatedAt;
    if (timestamp == null) return '';
    final diff = (now ?? DateTime.now()).difference(timestamp);
    if (diff.isNegative || diff.inSeconds < 45) return 'just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return '${timestamp.month}/${timestamp.day}';
  }
}

class QuickPreset {
  const QuickPreset({
    required this.text,
    required this.mood,
  });

  final String text;
  final CatMood mood;
}

const List<QuickPreset> kLoveNotePresets = [
  QuickPreset(text: 'Orange you glad we met? 🍊', mood: CatMood.orange),
  QuickPreset(text: 'Love you so much, my favorite human!', mood: CatMood.love),
  QuickPreset(text: 'Missing you extra right now 🧡', mood: CatMood.miss),
  QuickPreset(text: 'Sending you the biggest warm hug!', mood: CatMood.hug),
  QuickPreset(text: 'Sweet dreams, sleepyhead 💤', mood: CatMood.sleep),
  QuickPreset(text: 'You are the zest of my life! 🍊', mood: CatMood.orange),
];
