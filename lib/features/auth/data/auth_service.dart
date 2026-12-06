
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn.instance;

  bool _googleInitialized = false;

  // CURRENT USER
  User? get currentUser => _auth.currentUser;

  // AUTH STATE
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // GOOGLE INITIALIZATION
  Future<void> _initializeGoogle() async {
    if (!_googleInitialized) {
      await _googleSignIn.initialize();
      _googleInitialized = true;
    }
  }

  // EMAIL SIGN UP
  Future<UserCredential> signUpWithEmail(
    String email,
    String password,
  ) async {
    return _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  // EMAIL LOGIN
  Future<UserCredential> loginWithEmail(
    String email,
    String password,
  ) async {
    return _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  // EMAIL VERIFICATION
  Future<void> sendEmailVerification() async {
    final user = _auth.currentUser;

    if (user == null) {
      throw FirebaseAuthException(
        code: 'user-not-found',
        message: 'Please log in first.',
      );
    }

    if (!user.emailVerified) {
      await user.sendEmailVerification();
    }
  }

  // REFRESH USER DATA
  Future<void> reloadUser() async {
    await _auth.currentUser?.reload();
  }

  // FORGOT PASSWORD
  Future<void> forgotPassword(String email) async {
    await _auth.sendPasswordResetEmail(
      email: email.trim(),
    );
  }

  // GOOGLE SIGN-IN
  Future<UserCredential> signInWithGoogle() async {
    await _initializeGoogle();

    final googleUser = await _googleSignIn.authenticate();
    final googleAuth = googleUser.authentication;

    final credential = GoogleAuthProvider.credential(
      idToken: googleAuth.idToken,
    );

    return _auth.signInWithCredential(credential);
  }

  // LOGOUT
  Future<void> logout() async {
    await _auth.signOut();
    await _googleSignIn.signOut();
  }
}
