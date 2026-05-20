import 'package:firebase_auth/firebase_auth.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Future<User?> registerWithEmailAndPassword(
      String email, String password) async {
    try {
      UserCredential result = await _auth.createUserWithEmailAndPassword(
          email: email, password: password);
      return result.user;
    } catch (error) {
      rethrow;
    }
  }

  Future<User?> loginWithEmailAndPassword(String email, String password) async {
    final normalizedInput = email.trim().toLowerCase();

    // Accept either a full email or just the local-part (e.g. matric no/admin).
    final candidateEmails = normalizedInput.contains('@')
        ? <String>[normalizedInput]
        : <String>[
            '$normalizedInput@siswa.unimas.my',
            '$normalizedInput@students.unimas.my',
            '$normalizedInput@unimas.my',
          ];

    FirebaseAuthException? wrongPasswordError;

    for (final candidateEmail in candidateEmails) {
      try {
        UserCredential result = await _auth.signInWithEmailAndPassword(
          email: candidateEmail,
          password: password,
        );
        return result.user;
      } on FirebaseAuthException catch (e) {
        if (e.code == 'user-not-found' || e.code == 'invalid-email') {
          continue;
        }

        if (e.code == 'wrong-password') {
          wrongPasswordError = e;
          continue;
        }

        rethrow;
      }
    }

    if (wrongPasswordError != null) {
      throw wrongPasswordError;
    }

    throw FirebaseAuthException(
      code: 'user-not-found',
      message: 'No user found for this credential.',
    );
  }

  Future<void> sendEmailVerification(User user) async {
    try {
      if (!user.emailVerified) {
        await user.sendEmailVerification();
      }
    } catch (error) {
      rethrow;
    }
  }

  Future<void> resendVerificationEmail() async {
    try {
      final user = _auth.currentUser;
      if (user == null) {
        throw FirebaseAuthException(
          code: 'no-current-user',
          message: 'No signed-in user found.',
        );
      }

      if (!user.emailVerified) {
        await user.sendEmailVerification();
      }
    } catch (error) {
      rethrow;
    }
  }

  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim().toLowerCase());
    } catch (error) {
      rethrow;
    }
  }

  Future<void> signOut() async {
    try {
      await _auth.signOut();
    } catch (error) {
      rethrow;
    }
  }

  Stream<User?> get user {
    return _auth.authStateChanges();
  }
}
