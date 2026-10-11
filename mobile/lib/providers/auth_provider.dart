import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../services/auth_service.dart';

enum AuthStatus { unknown, authenticated, unauthenticated }

/// App-wide auth state. Wraps [AuthService] so screens never touch
/// FirebaseAuth directly — they call methods on this provider and read
/// [user] / [status] / [isLoading] / [errorMessage].
class AuthProvider extends ChangeNotifier {
  final AuthService _authService;
  late final StreamSubscription<User?> _authSub;

  AuthProvider({AuthService? authService}) : _authService = authService ?? AuthService() {
    _authSub = _authService.authStateChanges.listen((user) {
      _user = user;
      _status = user == null ? AuthStatus.unauthenticated : AuthStatus.authenticated;
      notifyListeners();
    });
  }

  User? _user;
  AuthStatus _status = AuthStatus.unknown;
  bool _isLoading = false;
  String? _errorMessage;

  User? get user => _user;
  AuthStatus get status => _status;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isEmailVerified => _user?.emailVerified ?? false;

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  Future<bool> register({required String name, required String email, required String password}) async {
    return _run(() async {
      final user = await _authService.registerWithEmail(name: name, email: email, password: password);
      _user = user;
    });
  }

  Future<bool> login({required String email, required String password}) async {
    return _run(() async {
      final user = await _authService.signInWithEmail(email: email, password: password);
      _user = user;
    });
  }

  Future<bool> forgotPassword(String email) async {
    return _run(() => _authService.sendPasswordResetEmail(email));
  }

  Future<bool> resendVerificationEmail() async {
    return _run(() => _authService.resendVerificationEmail());
  }

  Future<bool> refreshUser() async {
    return _run(() async {
      _user = await _authService.refreshUser();
    });
  }

  Future<bool> updateProfileName(String newName) async {
    return _run(() async {
      _user = await _authService.updateProfileName(newName);
    });
  }

  Future<void> logout() async {
    await _authService.signOut();
    _user = null;
    _status = AuthStatus.unauthenticated;
    notifyListeners();
  }

  /// Runs an async auth action with shared loading/error handling.
  /// Returns true on success, false on failure (with errorMessage set).
  Future<bool> _run(Future<void> Function() action) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await action();
      _isLoading = false;
      notifyListeners();
      return true;
    } on AuthFailure catch (e) {
      _isLoading = false;
      _errorMessage = e.message;
      notifyListeners();
      return false;
    } catch (e) {
      _isLoading = false;
      _errorMessage = 'Something went wrong. Please try again.';
      notifyListeners();
      return false;
    }
  }

  @override
  void dispose() {
    _authSub.cancel();
    super.dispose();
  }
}
