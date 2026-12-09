import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/widgets.dart';

import 'app.dart';
import 'core/data/firestore_connection.dart';
import 'core/di/injection_container.dart';

Future<void> bootstrap(FirebaseOptions firebaseOptions) async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: firebaseOptions);
  WidgetsBinding.instance.addObserver(_ConnectionWatcher());
  initDependencies();
  runApp(const DeskBookApp());
  unawaited(_warmUpFirestore());
}

Future<void> _warmUpFirestore() async {
  try {
    await FirebaseFirestore.instance
        .collection('offices')
        .limit(1)
        .get(const GetOptions(source: Source.server))
        .timeout(const Duration(seconds: 10));
  } catch (_) {
  }
}

class _ConnectionWatcher with WidgetsBindingObserver {
  DateTime? _pausedAt;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _pausedAt = DateTime.now();
    } else if (state == AppLifecycleState.resumed) {
      final pausedAt = _pausedAt;
      _pausedAt = null;
      if (pausedAt != null &&
          DateTime.now().difference(pausedAt) > const Duration(seconds: 30)) {
        FirestoreConnection.reset();
      }
    }
  }
}
