import 'package:firebase_auth/firebase_auth.dart';

/// Thin wrapper around FirebaseAuth. This is the ONLY place in the app
/// that talks to `firebase_auth` directly — screens and providers go
/// through this service, never FirebaseAuth.instance itself.
///
/// Firebase Authentication is used ONLY for register/login/logout/
/// forgot-password/email-verification/auth-state, per the project's ₹0
/// requirement. No Firestore, no Firebase Storage.
class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Emits the current user whenever sign-in state changes (including on
  /// app start). Null = signed out.
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  User? get currentUser => _auth.currentUser;

  Future<User> registerWithEmail({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(email: email, password: password);
      final user = credential.user;
      if (user == null) {
        throw AuthFailure('Registration failed. Please try again.');
      }
      await user.updateDisplayName(name.trim());
      await user.sendEmailVerification();
      await user.reload();
      return _auth.currentUser!;
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(_mapError(e));
    }
  }

  Future<User> signInWithEmail({required String email, required String password}) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(email: email, password: password);
      final user = credential.user;
      if (user == null) {
        throw AuthFailure('Login failed. Please try again.');
      }
      return user;
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(_mapError(e));
    }
  }

  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(_mapError(e));
    }
  }

  Future<void> resendVerificationEmail() async {
    final user = _auth.currentUser;
    if (user == null) throw AuthFailure('No user is currently signed in.');
    try {
      await user.sendEmailVerification();
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(_mapError(e));
    }
  }

  /// Re-fetches the user's latest state from Firebase (used after the user
  /// taps a verification link, then returns to the app and hits "I've verified").
  Future<User?> refreshUser() async {
    final user = _auth.currentUser;
    if (user == null) return null;
    await user.reload();
    return _auth.currentUser;
  }

  Future<User?> updateProfileName(String newName) async {
    final user = _auth.currentUser;
    if (user == null) throw AuthFailure('No user is currently signed in.');
    try {
      await user.updateDisplayName(newName.trim());
      await user.reload();
      return _auth.currentUser;
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(_mapError(e));
    }
  }

  Future<void> signOut() async {
    await _auth.signOut();
  }

  String _mapError(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return 'That email address looks invalid.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'user-not-found':
        return 'No account found with that email.';
      case 'wrong-password':
      case 'invalid-credential':
        return 'Incorrect email or password.';
      case 'email-already-in-use':
        return 'An account already exists with that email.';
      case 'weak-password':
        return 'Please choose a stronger password (at least 6 characters).';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a moment and try again.';
      case 'network-request-failed':
        return 'Network error. Check your connection and try again.';
      default:
        return e.message ?? 'Something went wrong. Please try again.';
    }
  }
}

/// User-facing auth error. Screens catch this and show `message` directly
/// instead of a raw FirebaseAuthException.
class AuthFailure implements Exception {
  final String message;
  AuthFailure(this.message);

  @override
  String toString() => message;
}
