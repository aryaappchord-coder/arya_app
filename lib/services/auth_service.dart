// lib/services/auth_service.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AuthService {
  // ------ Singleton ------
  AuthService._();
  static final AuthService instance = AuthService._();

  /// Eski kullanımla uyumluluk: AuthService() çağrıları instance'ı döner.
  factory AuthService() => instance;

  // ------ Değişkenler ------
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ------ Akışlar / Basit işlemler ------
  Stream<User?> authState() => _auth.authStateChanges();
  Future<void> signOut() => _auth.signOut();

  Future<UserCredential> signIn({
    required String email,
    required String password,
  }) async {
    final cred = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    return cred;
  }

  // ------ Kayıt + Firestore yazma ------
  /// Kayıt olur, ardından hem `users/{uid}` hem de `usernames/{username}` belgelerini yazar.
  Future<UserCredential> register({
    required String email,
    required String password,
    required String username,
  }) async {
    // 1) Auth: kullanıcıyı oluştur
    final cred = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final uid = cred.user!.uid;

    // 2) Kullanıcı adı çakışmasını kontrol et
    final uname = username.trim();
    final usernameRef = _db.collection('usernames').doc(uname);
    final exists = await usernameRef.get();
    if (exists.exists) {
      // Hesabı geri al, kullanıcı adı boşuna rezerve olmasın
      await cred.user!.delete();
      throw FirebaseAuthException(
        code: 'username-already-in-use',
        message: 'Bu kullanıcı adı zaten kullanılıyor.',
      );
    }

    // 3) Firestore'a atomik yaz (batch)
    final userRef = _db.collection('users').doc(uid);

    final batch = _db.batch();
    batch.set(userRef, {
      'email': email.trim(),
      'username': uname,
      'recentSongIds': <String>[],
      'songViews': <String, int>{},
      'createdAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    batch.set(usernameRef, {
      'uid': uid,
      'createdAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    await batch.commit();

    // (İsteğe bağlı) displayName güncelle
    try {
      await cred.user!.updateDisplayName(uname);
    } catch (_) {}

    return cred;
  }

  // ------ Kendini tamamlama / Tanı ------
  /// Profil belgesi yoksa varsayılanıyla oluşturur.
  Future<void> ensureUserProfile() async {
    final user = _auth.currentUser;
    if (user == null) return;

    final userRef = _db.collection('users').doc(user.uid);
    final snap = await userRef.get();
    if (!snap.exists) {
      await userRef.set({
        'email': user.email ?? '',
        'username': user.displayName ?? 'user_${user.uid.substring(0, 6)}',
        'recentSongIds': <String>[],
        'songViews': <String, int>{},
        'createdAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }
  }

  /// Basit yazma testi (diag): her ortamda küçük bir belge ekler.
  Future<void> diagWritePing() async {
    final user = _auth.currentUser;
    await _db.collection('diag_ping').add({
      'uid': user?.uid,
      'at': FieldValue.serverTimestamp(),
      'platform': 'flutter',
    });
  }
}
