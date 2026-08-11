import 'package:firebase_auth/firebase_auth.dart';
import '../services/auth_service.dart';

class AuthRepository {
  final AuthService _authService;

  AuthRepository({AuthService? authService})
    : _authService = authService ?? AuthService();

  Stream<User?> authStateChanges() => _authService.authStateChanges();

  bool get isGoogleSignInSupported => _authService.isGoogleSignInSupported;

  User? get currentUser => _authService.currentUser;

  Future<UserCredential> signInWithGoogle() => _authService.signInWithGoogle();

  Future<void> signOut() => _authService.signOut();
}
