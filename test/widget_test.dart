import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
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

  test('LoveNote.fromMap parses fields with cozy defaults', () {
    final note = LoveNote.fromMap({
      'note': 'Orange you glad we met? 🍊',
      'sender': 'Alex',
      'mood': 'orange',
    });
    expect(note.note, 'Orange you glad we met? 🍊');
    expect(note.sender, 'Alex');
    expect(note.mood, CatMood.orange);

    final fallback = LoveNote.fromMap({});
    expect(fallback.note, LoveNote.placeholder.note);
    expect(fallback.sender, LoveNote.placeholder.sender);
  });

  test('StorageService normalizes couple code cleanly', () {
    expect(StorageService.normalizeCode('  orange 42!  '), 'ORANGE42');
    expect(StorageService.normalizeCode('peach-77'), 'PEACH-77');
  });

  testWidgets('Orange Cat Notes renders preview, mood chips, and presets',
      (tester) async {
    await tester.pumpWidget(
      const OrangeCatNotesApp(firebaseReady: false),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Orange Cat Notes'), findsOneWidget);
    expect(find.text('ORANGE-123'), findsOneWidget);
    expect(find.text('Pick a Cat Mood'), findsOneWidget);
    expect(find.text('Send to Shared Widget'), findsOneWidget);
    expect(find.text('Orange you glad we met? 🍊'), findsWidgets);
  });
}
