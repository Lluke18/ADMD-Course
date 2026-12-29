import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';

/// Maps a Firebase Auth error [code] to a user-facing message.
///
/// Sign-in credential failures intentionally share one generic message so
/// attackers cannot enumerate whether an email address is registered.
String mapAuthError(String code) {
  switch (code) {
    case 'invalid-credential':
    case 'user-not-found':
    case 'wrong-password':
    case 'INVALID_LOGIN_CREDENTIALS':
      return 'Invalid email or password.';
    case 'invalid-email':
      return 'Please enter a valid email address.';
    case 'email-already-in-use':
      return 'An account with this email already exists.';
    case 'weak-password':
      return 'Password is too weak. Use at least 6 characters.';
    case 'user-disabled':
      return 'This account has been disabled.';
    case 'too-many-requests':
      return 'Too many attempts. Please try again later.';
    case 'network-request-failed':
      return 'Network error. Check your connection and try again.';
    case 'operation-not-allowed':
      return 'This sign-in method is not enabled.';
    case 'account-exists-with-different-credential':
      return 'An account already exists with a different sign-in method.';
    default:
      return 'Authentication failed. Please try again.';
  }
}

/// Thrown when an interactive third-party sign-in flow is canceled by the user.
class AuthCanceledException implements Exception {
  const AuthCanceledException();
}

/// Coordinates Firebase Auth and Google Sign-In sessions.
class AuthService {
  AuthService({FirebaseAuth? auth, GoogleSignIn? googleSignIn})
      : _authOverride = auth,
        _googleSignInOverride = googleSignIn;

  final FirebaseAuth? _authOverride;
  final GoogleSignIn? _googleSignInOverride;
  bool _googleInitialized = false;

  FirebaseAuth get _auth => _authOverride ?? FirebaseAuth.instance;
  GoogleSignIn get _googleSignIn =>
      _googleSignInOverride ?? GoogleSignIn.instance;

  /// Emits auth state changes from Firebase Auth.
  Stream<User?> authStateChanges() => _auth.authStateChanges();

  /// Live current user getter; intentionally never cached in a field.
  User? get currentUser => _auth.currentUser;

  /// Initializes Google Sign-In once before the first interactive sign-in.
  Future<void> initialize() async {
    if (_googleInitialized) return;
    try {
      await _googleSignIn.initialize();
      _googleInitialized = true;
    } on UnimplementedError {
      // Google Sign-In does not have a native implementation on all desktops.
    } on MissingPluginException {
      // Safe fallback in test or non-mobile environments.
    }
  }

  /// Creates a new user with email and password.
  Future<void> signUp(String email, String pw) async {
    try {
      await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: pw,
      );
    } on FirebaseAuthException catch (e) {
      throw mapAuthError(e.code);
    }
  }

  /// Signs in an existing user with email and password.
  Future<void> signIn(String email, String pw) async {
    try {
      await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: pw,
      );
    } on FirebaseAuthException catch (e) {
      throw mapAuthError(e.code);
    }
  }

  /// Authenticates with Google and exchanges the ID token for a Firebase session.
  Future<UserCredential> signInWithGoogle() async {
    await initialize();
    try {
      final account = await _googleSignIn.authenticate();
      final token = account.authentication.idToken;
      if (token == null) {
        throw 'Google sign-in did not return an ID token.';
      }
      final cred = GoogleAuthProvider.credential(idToken: token);
      return await _auth.signInWithCredential(cred);
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        throw const AuthCanceledException();
      }
      throw 'Google sign-in failed (${e.code.name}).';
    } on FirebaseAuthException catch (e) {
      throw mapAuthError(e.code);
    }
  }

  /// Clears both Firebase Auth and Google Sign-In sessions.
  Future<void> signOut() async {
    await _auth.signOut();
    try {
      await _googleSignIn.signOut();
    } on UnimplementedError {
      // Ignore on platforms without Google Sign-In support.
    } on MissingPluginException {
      // Ignore in test or non-mobile environments.
    }
  }
}
