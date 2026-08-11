import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthService {
  final FirebaseAuth _firebaseAuth;
  GoogleSignIn? _googleSignIn;

  AuthService({FirebaseAuth? firebaseAuth, GoogleSignIn? googleSignIn})
    : _firebaseAuth = firebaseAuth ?? FirebaseAuth.instance {
    _googleSignIn = googleSignIn;
  }

  GoogleSignIn _getGoogleSignIn() {
    if (_googleSignIn != null) {
      return _googleSignIn!;
    }
    
    // Initialize GoogleSignIn lazily
    debugPrint('[AuthService] Initializing GoogleSignIn');
    try {
      _googleSignIn = GoogleSignIn(scopes: <String>['email', 'profile']);
      return _googleSignIn!;
    } catch (e) {
      debugPrint('[AuthService] Failed to initialize GoogleSignIn: $e');
      rethrow;
    }
  }

  Stream<User?> authStateChanges() {
    debugPrint('[AuthService] Getting auth state changes stream');
    return _firebaseAuth.authStateChanges();
  }

  bool get isGoogleSignInSupported {
    // Google Sign-In is only supported on Android and iOS
    // Web requires OAuth clientId configuration in Firebase Console
    // Windows has no google_sign_in plugin implementation
    if (kIsWeb) {
      return false;
    }
    return defaultTargetPlatform == TargetPlatform.android ||
           defaultTargetPlatform == TargetPlatform.iOS;
  }

  User? get currentUser => _firebaseAuth.currentUser;

  Future<UserCredential> signInWithGoogle() async {
    if (!isGoogleSignInSupported) {
      throw UnsupportedError(
        'Google Sign-In is only available on Android and iOS. '
        'Web requires OAuth configuration, Windows is not supported.',
      );
    }
    final googleSignIn = _getGoogleSignIn();
    final GoogleSignInAccount? googleUser = await googleSignIn.signIn();
    if (googleUser == null) {
      throw SignInCanceledException();
    }

    final GoogleSignInAuthentication googleAuth =
        await googleUser.authentication;

    final String? idToken = googleAuth.idToken;
    final String? accessToken = googleAuth.accessToken;

    if (idToken == null || accessToken == null) {
      throw FirebaseAuthException(
        code: 'invalid-credentials',
        message: 'Missing Google authentication tokens.',
      );
    }

    final AuthCredential credential = GoogleAuthProvider.credential(
      idToken: idToken,
      accessToken: accessToken,
    );

    return await _firebaseAuth.signInWithCredential(credential);
  }

  Future<void> signOut() async {
    await _firebaseAuth.signOut();
    try {
      final googleSignIn = _googleSignIn;
      if (googleSignIn != null) {
        await googleSignIn.signOut();
      }
    } catch (_) {
      // Ignored: we still want to clear Firebase auth state.
    }
  }
}

class SignInCanceledException implements Exception {}
