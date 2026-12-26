import 'package:cloud_firestore/cloud_firestore.dart';

import 'cat_mood.dart';

class LoveNote {
  const LoveNote({
    required this.note,
    required this.sender,
    required this.mood,
    this.updatedAt,
  });

  static const int maxNoteLength = 64;

  static const LoveNote placeholder = LoveNote(
    note: 'Orange you glad we met? 🍊',
    sender: 'Orange Cat',
    mood: CatMood.orange,
  );

  final String note;
  final String sender;
  final CatMood mood;
  final DateTime? updatedAt;

  factory LoveNote.fromMap(Map<String, dynamic> data) {
    final rawNote = (data['note'] as String?)?.trim() ?? '';
    final rawSender = (data['sender'] as String?)?.trim() ?? '';
    final rawMood = data['mood'] as String?;
    final rawUpdated = data['updatedAt'];

    DateTime? parsedDate;
    if (rawUpdated is Timestamp) {
      parsedDate = rawUpdated.toDate();
    } else if (rawUpdated is DateTime) {
      parsedDate = rawUpdated;
    } else if (rawUpdated is String) {
      parsedDate = DateTime.tryParse(rawUpdated);
    }

    return LoveNote(
      note: rawNote.isEmpty ? placeholder.note : rawNote,
      sender: rawSender.isEmpty ? placeholder.sender : rawSender,
      mood: CatMood.fromId(rawMood),
      updatedAt: parsedDate,
    );
  }

  Map<String, dynamic> toFirestoreMap() => {
        'note': note.trim(),
        'sender': sender.trim(),
        'mood': mood.id,
        'updatedAt': FieldValue.serverTimestamp(),
      };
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
  QuickPreset(text: 'You are zest of my life! 🍊', mood: CatMood.orange),
];
