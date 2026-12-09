import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../error/exceptions.dart';
import 'firestore_connection.dart';

Future<T> guardFirebase<T>(
  Future<T> Function() action, {
  bool retryOnNetwork = false,
  Duration timeout = const Duration(seconds: 15),
}) async {
  _active++;
  var counted = true;
  void finish() {
    if (counted) {
      counted = false;
      _active--;
    }
  }

  try {
    return await _attempt(action, timeout);
  } on NetworkException catch (e) {
    finish();
    if (kDebugMode) {
      debugPrint('Firebase call failed (${e.message}); others running: $_active');
    }
    if (_active == 0) await FirestoreConnection.reset();
    if (!retryOnNetwork) rethrow;
    _active++;
    counted = true;
    return await _attempt(action, timeout);
  } finally {
    finish();
  }
}

int _active = 0;

Future<T> _attempt<T>(Future<T> Function() action, Duration timeout) async {
  try {
    return await action().timeout(timeout);
  } on TimeoutException {
    throw const NetworkException('The request timed out');
  } on FirebaseException catch (e) {
    throw _map(e);
  }
}

AppException _map(FirebaseException e) {
  switch (e.code) {
    case 'unavailable':
    case 'network-request-failed':
    case 'deadline-exceeded':
      return const NetworkException('No connection');
    case 'permission-denied':
    case 'unauthenticated':
      return const PermissionException('Not allowed');
    case 'invalid-credential':
    case 'wrong-password':
    case 'user-not-found':
      return const ServerException('Wrong email or password');
    case 'invalid-email':
      return const ServerException('Enter a valid email');
    case 'email-already-in-use':
      return const ServerException('This email is already registered');
    case 'weak-password':
      return const ServerException('Password is too weak');
    case 'too-many-requests':
      return const ServerException('Too many attempts, try again later');
    case 'user-disabled':
      return const ServerException('This account is disabled');
    default:
      return ServerException(e.message ?? 'Server error');
  }
}
