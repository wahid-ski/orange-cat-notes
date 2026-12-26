import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';

import '../models/love_note.dart';

class NoteSyncService {
  NoteSyncService({FirebaseFirestore? firestore})
      : _firestoreOverride = firestore;

  static const String androidWidgetProviderName = 'OrangeCatWidgetProvider';
  static const String qualifiedAndroidWidgetProviderName =
      'com.lovecat.app.OrangeCatWidgetProvider';

  final FirebaseFirestore? _firestoreOverride;

  FirebaseFirestore get _firestore =>
      _firestoreOverride ?? FirebaseFirestore.instance;

  DocumentReference<Map<String, dynamic>> _coupleDoc(String coupleCode) {
    return _firestore.collection('couples').doc(coupleCode);
  }

  Stream<LoveNote?> watchCoupleNote(String coupleCode) {
    return _coupleDoc(coupleCode).snapshots().map((snapshot) {
      final data = snapshot.data();
      if (data == null || data.isEmpty) return null;
      return LoveNote.fromMap(data);
    });
  }

  Future<void> sendNote({
    required String coupleCode,
    required LoveNote note,
  }) async {
    await _coupleDoc(coupleCode).set(
      note.toFirestoreMap(),
      SetOptions(merge: true),
    );
  }

  Future<void> pushToHomeWidget(LoveNote loveNote) async {
    try {
      await Future.wait([
        HomeWidget.saveWidgetData<String>('note', loveNote.note),
        HomeWidget.saveWidgetData<String>('sender', loveNote.sender),
        HomeWidget.saveWidgetData<String>('mood', loveNote.mood.id),
      ]);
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
}
