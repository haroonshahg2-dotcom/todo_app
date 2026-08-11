import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import '../services/auth_service.dart';
import 'package:flutter/material.dart';
import '../models/user_model.dart';
import '../repositories/auth_repository.dart';

class AuthViewModel extends ChangeNotifier {
  final AuthRepository _authRepository;
  StreamSubscription<User?>? _authSubscription;

  AuthViewModel({AuthRepository? authRepository})
    : _authRepository = authRepository ?? AuthRepository();

  UserModel? _user;
  String? _errorMessage;
  bool _isLoading = false;
  bool _isInitialized = false;

  UserModel? get user => _user;
  String? get errorMessage => _errorMessage;
  bool get isLoading => _isLoading;
  bool get isInitialized => _isInitialized;
  bool get isAuthenticated => _user != null;
  bool get supportsGoogleSignIn => _authRepository.isGoogleSignInSupported;

  void initialize() {
    _setLoading(true);
    debugPrint('[AuthVM] initialize() called');
    
    try {
      debugPrint('[AuthVM] Setting up auth state stream...');
      _authSubscription = _authRepository.authStateChanges().listen(
        (firebaseUser) {
          debugPrint('[AuthVM] Auth state changed: ${firebaseUser?.email ?? 'null'}');
          if (firebaseUser != null) {
            _user = UserModel.fromFirebase(firebaseUser);
          } else {
            _user = null;
          }
          _isInitialized = true;
          _setLoading(false);
          notifyListeners();
        },
        onError: (error) {
          debugPrint('[AuthVM] Auth state stream error: $error');
          _errorMessage = 'Auth error: $error';
          _isInitialized = true;
          _setLoading(false);
          notifyListeners();
        },
      );
      
      // Safety timeout: mark initialized after 3 seconds if no auth event received
      Future.delayed(const Duration(seconds: 3), () {
        if (!_isInitialized) {
          debugPrint('[AuthVM] Initialization timeout - forcing initialized');
          _isInitialized = true;
          _setLoading(false);
          notifyListeners();
        }
      });
    } catch (e, st) {
      debugPrint('[AuthVM] Initialize error: $e');
      debugPrintStack(stackTrace: st);
      _errorMessage = 'Initialization failed: $e';
      _isInitialized = true;
      _setLoading(false);
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }

  Future<void> signInWithGoogle() async {
    _setLoading(true);
    _errorMessage = null;
    notifyListeners();

    try {
      final UserCredential credential = await _authRepository.signInWithGoogle();
      final User? firebaseUser = credential.user;
      if (firebaseUser == null) {
        throw FirebaseAuthException(
          code: 'no-user',
          message: 'Unable to obtain authenticated user.',
        );
      }
      _user = UserModel.fromFirebase(firebaseUser);
    } on FirebaseAuthException catch (e, st) {
      debugPrint('FirebaseAuthException during sign-in: ${e.code} ${e.message}');
      debugPrintStack(stackTrace: st);
      _errorMessage = _mapFirebaseAuthException(e);
    } on SignInCanceledException {
      _errorMessage = 'Google sign-in was canceled.';
    } on UnsupportedError catch (e) {
      _errorMessage = e.message ?? 'This platform does not support Google Sign-In.';
    } catch (e, st) {
      debugPrint('Unexpected error during sign-in: $e');
      debugPrintStack(stackTrace: st);
      _errorMessage = 'An unexpected error occurred during sign-in. ${e.toString()}';
    } finally {
      _setLoading(false);
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    _setLoading(true);
    _errorMessage = null;
    notifyListeners();

    try {
      await _authRepository.signOut();
      _user = null;
    } catch (_) {
      _errorMessage = 'Unable to sign out. Please try again.';
    } finally {
      _setLoading(false);
      notifyListeners();
    }
  }

  void _setLoading(bool value) {
    _isLoading = value;
  }

  String _mapFirebaseAuthException(FirebaseAuthException exception) {
    switch (exception.code) {
      case 'account-exists-with-different-credential':
        return 'An account already exists with a different sign-in method.';
      case 'invalid-credential':
      case 'invalid-credentials':
        return 'The Google credentials are invalid. Please try again.';
      case 'operation-not-allowed':
        return 'Google sign-in is not enabled for this project.';
      case 'user-disabled':
        return 'This user has been disabled.';
      case 'user-not-found':
        return 'No user found for that account.';
      case 'wrong-password':
        return 'Incorrect password.';
      case 'network-request-failed':
        return 'Network error. Check your connection and try again.';
      case 'popup-closed-by-user':
      case 'sign_in_canceled':
        return 'Google sign-in was canceled.';
      default:
        return exception.message ?? 'Authentication failed. Please try again.';
    }
  }
}
