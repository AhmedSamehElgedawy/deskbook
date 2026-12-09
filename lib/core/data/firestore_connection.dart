import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

class FirestoreConnection {
  FirestoreConnection._();

  static Future<void>? _running;
  static DateTime? _lastReset;
  static const _minGap = Duration(seconds: 3);

  static Future<void> reset({bool force = false}) {
    final running = _running;
    if (running != null) return running;
    final last = _lastReset;
    if (!force && last != null && DateTime.now().difference(last) < _minGap) {
      return Future<void>.value();
    }
    final run = _cycle();
    _running = run;
    return run.whenComplete(() => _running = null);
  }

  static Future<void> _cycle() async {
    try {
      final db = FirebaseFirestore.instance;
      try {
        await db.disableNetwork().timeout(const Duration(seconds: 5));
      } catch (_) {
      }
      await db.enableNetwork().timeout(const Duration(seconds: 10));
    } catch (_) {
    }
    _lastReset = DateTime.now();
  }
}
