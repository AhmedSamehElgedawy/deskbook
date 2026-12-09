import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../../core/data/firebase_guard.dart';
import '../../../../core/error/exceptions.dart';
import '../../domain/entities/app_user.dart';
import '../models/user_model.dart';

abstract class AuthRemoteDataSource {
  Future<AppUser> register({
    required String name,
    required String email,
    required String password,
    required UserRole role,
  });
  Future<AppUser> signIn({required String email, required String password});
  Future<void> signOut();
  Future<AppUser?> currentUser();
}

class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  AuthRemoteDataSourceImpl(this._auth, this._db);

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  @override
  Future<AppUser> register({
    required String name,
    required String email,
    required String password,
    required UserRole role,
  }) => guardFirebase(() async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    final firebaseUser = credential.user!;
    try {
      await _db.collection('users').doc(firebaseUser.uid).set({
        'name': name,
        'email': email,
        'role': role.name,
        'created_at': Timestamp.now(),
      });
    } catch (_) {
      await firebaseUser.delete();
      rethrow;
    }
    return AppUser(id: firebaseUser.uid, name: name, email: email, role: role);
  });

  @override
  Future<AppUser> signIn({required String email, required String password}) =>
      guardFirebase(() async {
        final credential = await _auth.signInWithEmailAndPassword(
          email: email,
          password: password,
        );
        final uid = credential.user!.uid;
        final profile = await _readProfile(uid);
        if (profile == null) {
          await _auth.signOut();
          throw const ServerException('Account profile not found');
        }
        return profile;
      });

  @override
  Future<void> signOut() => guardFirebase(_auth.signOut);

  @override
  Future<AppUser?> currentUser() => guardFirebase(() async {
    final firebaseUser = _auth.currentUser;
    if (firebaseUser == null) return null;
    return _readProfile(firebaseUser.uid);
  });

  Future<AppUser?> _readProfile(String uid) async {
    final doc = _db.collection('users').doc(uid);
    AppUser? cachedUser;
    try {
      final cached = await doc.get(const GetOptions(source: Source.cache));
      final data = cached.data();
      if (data != null) cachedUser = UserModel.fromFirestore(uid, data);
    } on FirebaseException {
      cachedUser = null;
    }
    if (cachedUser != null) return cachedUser;
    final snapshot = await doc.get(const GetOptions(source: Source.server));
    final data = snapshot.data();
    if (data == null) return null;
    return UserModel.fromFirestore(uid, data);
  }
}
