import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orange_cat_widget/main.dart';
import 'package:orange_cat_widget/models/cat_mood.dart';
import 'package:orange_cat_widget/models/love_note.dart';
import 'package:orange_cat_widget/services/storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const homeWidgetChannel = MethodChannel('home_widget');

  setUp(() {
    SharedPreferences.setMockInitialValues({
      'couple_nickname': 'Maya',
      'couple_secret_code': 'ORANGE-123',
    });
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(homeWidgetChannel, (call) async {
      if (call.method == 'isRequestPinWidgetSupported') {
        return false;
      }
      return true;
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(homeWidgetChannel, null);
  });

  test('CatMood.fromId parses all 5 moods and defaults safely', () {
    expect(CatMood.fromId('love'), CatMood.love);
    expect(CatMood.fromId('MISS'), CatMood.miss);
    expect(CatMood.fromId(' hug '), CatMood.hug);
    expect(CatMood.fromId('orange'), CatMood.orange);
    expect(CatMood.fromId('sleep'), CatMood.sleep);
    expect(CatMood.fromId('unknown'), CatMood.love);
  });

  test('LoveNote.fromMap parses Supabase updated_at and defaults safely', () {
    final note = LoveNote.fromMap({
      'note': 'Orange you glad we met? 🍊',
      'sender': 'Alex',
      'mood': 'orange',
      'updated_at': '2026-12-27T03:00:00Z',
    });
    expect(note.note, 'Orange you glad we met? 🍊');
    expect(note.sender, 'Alex');
    expect(note.mood, CatMood.orange);
    expect(note.updatedAt, isNotNull);

    final row = note.toSupabaseMap('ORANGE-123');
    expect(row['code'], 'ORANGE-123');
    expect(row['note'], 'Orange you glad we met? 🍊');
    expect(row['sender'], 'Alex');
    expect(row['mood'], 'orange');
    expect(row['updated_at'], isA<String>());

    final fallback = LoveNote.fromMap({});
    expect(fallback.note, LoveNote.placeholder.note);
    expect(fallback.sender, LoveNote.placeholder.sender);
  });

  test('LoveNote.formatRelativeTime formats cleanly', () {
    final now = DateTime.utc(2026, 12, 27, 4, 0);
    expect(
      LoveNote(
        note: 'hi',
        sender: 'A',
        mood: CatMood.love,
        updatedAt: now.subtract(const Duration(seconds: 20)),
      ).formatRelativeTime(now: now),
      'just now',
    );
    expect(
      LoveNote(
        note: 'hi',
        sender: 'A',
        mood: CatMood.love,
        updatedAt: now.subtract(const Duration(minutes: 5)),
      ).formatRelativeTime(now: now),
      '5m ago',
    );
    expect(
      LoveNote(
        note: 'hi',
        sender: 'A',
        mood: CatMood.love,
        updatedAt: now.subtract(const Duration(hours: 3)),
      ).formatRelativeTime(now: now),
      '3h ago',
    );
  });

  test('StorageService normalizes and clamps couple code cleanly', () {
    expect(StorageService.normalizeCode('  orange 42!  '), 'ORANGE42');
    expect(StorageService.normalizeCode('peach-77'), 'PEACH-77');
    expect(
      StorageService.normalizeCode('A' * 30).length,
      StorageService.maxCodeLength,
    );
  });

  testWidgets('Orange Cat Notes renders preview, share action, and presets',
      (tester) async {
    await tester.pumpWidget(
      const OrangeCatNotesApp(supabaseReady: false),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Orange Cat Notes'), findsOneWidget);
    expect(find.text('ORANGE-123'), findsOneWidget);
    expect(find.text('Share code (WhatsApp)'), findsOneWidget);
    expect(find.text('Pick a Cat Mood'), findsOneWidget);
    await tester.drag(find.byType(ListView), const Offset(0, -350));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('Send to Shared Widget'), findsOneWidget);
    expect(find.text('Orange you glad we met? 🍊'), findsWidgets);
  });

  testWidgets('Tapping a cat mood chip immediately updates the preview card',
      (tester) async {
    await tester.pumpWidget(
      const OrangeCatNotesApp(supabaseReady: false),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // Initially orange mood badge (preview + chip = 2 matches for Orange)
    expect(find.text('💖 Love'), findsOneWidget);

    await tester.tap(find.text('💖 Love'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // Now both the preview badge and the chip show 💖 Love
    expect(find.text('💖 Love'), findsNWidgets(2));
    expect(find.text('Previewing draft'), findsOneWidget);
  });
}
