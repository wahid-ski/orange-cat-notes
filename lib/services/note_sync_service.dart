import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/love_note.dart';

class NoteSyncService {
  NoteSyncService({SupabaseClient? client}) : _clientOverride = client;

  static const String androidWidgetProviderName = 'OrangeCatWidgetProvider';
  static const String qualifiedAndroidWidgetProviderName =
      'com.lovecat.app.OrangeCatWidgetProvider';
  static const String tableName = 'couples';
  static const MethodChannel _shareChannel =
      MethodChannel('com.lovecat.app/share');
  static const MethodChannel _syncChannel =
      MethodChannel('com.lovecat.app/sync');

  final SupabaseClient? _clientOverride;

  SupabaseClient get _client => _clientOverride ?? Supabase.instance.client;

  Future<LoveNote?> fetchLatestNote(String coupleCode) async {
    final row = await _client
        .from(tableName)
        .select('code, note, sender, mood, updated_at')
        .eq('code', coupleCode)
        .maybeSingle();

    if (row == null) return null;
    return LoveNote.fromMap(row);
  }

  Stream<LoveNote?> watchCoupleNote(String coupleCode) {
    return _client
        .from(tableName)
        .stream(primaryKey: ['code'])
        .eq('code', coupleCode)
        .map((rows) {
          if (rows.isEmpty) return null;
          return LoveNote.fromMap(rows.first);
        });
  }

  Future<void> sendNote({
    required String coupleCode,
    required LoveNote note,
  }) async {
    await _client
        .from(tableName)
        .upsert(note.toSupabaseMap(coupleCode), onConflict: 'code');
  }

  Future<void> pushToHomeWidget(
    LoveNote loveNote, {
    String? coupleCode,
  }) async {
    try {
      final writes = <Future<bool?>>[
        HomeWidget.saveWidgetData<String>('note', loveNote.note),
        HomeWidget.saveWidgetData<String>('sender', loveNote.sender),
        HomeWidget.saveWidgetData<String>('mood', loveNote.mood.id),
        HomeWidget.saveWidgetData<String>(
          'updated_at',
          (loveNote.updatedAt ?? DateTime.now()).toUtc().toIso8601String(),
        ),
      ];
      if (coupleCode != null && coupleCode.trim().isNotEmpty) {
        writes.add(
          HomeWidget.saveWidgetData<String>('couple_code', coupleCode.trim()),
        );
      }
      await Future.wait(writes);
      await HomeWidget.updateWidget(
        androidName: androidWidgetProviderName,
        qualifiedAndroidName: qualifiedAndroidWidgetProviderName,
      );
    } catch (error) {
      debugPrint('Failed to update Android home widget: $error');
    }
  }

  Future<bool> isPinWidgetSupported() async {
    try {
      return (await HomeWidget.isRequestPinWidgetSupported()) ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<void> requestPinWidget() async {
    await HomeWidget.requestPinWidget(
      androidName: androidWidgetProviderName,
      qualifiedAndroidName: qualifiedAndroidWidgetProviderName,
    );
  }

  Future<void> shareCoupleInvite({
    required String coupleCode,
    required String nickname,
  }) async {
    final message =
        'Join me on Orange Cat Notes! 🍊💖\n'
        'Install the app, enter your nickname, and use our secret couple code:\n\n'
        '$coupleCode\n\n'
        '— $nickname';
    try {
      await _shareChannel.invokeMethod<bool>('shareText', {
        'text': message,
        'subject': 'Our Orange Cat Notes code: $coupleCode',
      });
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: message));
    }
  }

  Future<void> startBackgroundLiveSync() async {
    try {
      await _syncChannel.invokeMethod<bool>('startLiveSync');
    } catch (error) {
      debugPrint('Could not start background live sync: $error');
    }
  }
}
