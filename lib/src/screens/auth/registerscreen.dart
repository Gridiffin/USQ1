import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../services/authservice.dart';
import 'verifyemail.dart';
import 'loginscreen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  _RegisterScreenState createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _nameController = TextEditingController();
  final _matricIdController = TextEditingController();
  final AuthService _authService = AuthService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  String? _errorMessage;
  bool _isPasswordHidden = true;
  bool _isConfirmPasswordHidden = true;
  bool _isLoading = false;

  Future<bool> _isMatricIdUnique(String matricId) async {
    final querySnapshot = await _firestore
        .collection('users')
        .where('matricId', isEqualTo: matricId)
        .get();

    return querySnapshot.docs.isEmpty;
  }

  Future<void> _deleteAuthUserOnFailure(User user) async {
    try {
      await user.delete();
    } catch (_) {}
  }

  void _register() async {
    setState(() {
      _errorMessage = null;
      _isLoading = true; // Show loading indicator
    });

    // Normalize email input
    final email = _emailController.text.trim().toLowerCase();
    final password = _passwordController.text.trim();
    final confirmPassword = _confirmPasswordController.text.trim();
    final matricId = _matricIdController.text.trim();
    final name = _nameController.text.trim();

    // Fix #4: Validate full name is not empty
    if (name.isEmpty) {
      setState(() {
        _errorMessage = "Full Name cannot be empty.";
        _isLoading = false;
      });
      return;
    }

    // Full name must contain letters and spaces only.
    final fullNameRegex = RegExp(r'^[A-Za-z ]+$');
    if (!fullNameRegex.hasMatch(name)) {
      setState(() {
        _errorMessage = "Full Name only accepts letters.";
        _isLoading = false;
      });
      return;
    }

    // Fix #1: Properly validate UNIMAS email domain
    if (!email.contains('@') || !email.endsWith('.unimas.my')) {
      setState(() {
        _errorMessage =
            "Only UNIMAS emails are allowed (e.g. name@students.unimas.my).";
        _isLoading = false;
      });
      return;
    }

    // Fix #3: Enforce minimum password length before calling Firebase
    if (password.length < 6) {
      setState(() {
        _errorMessage = "Password must be at least 6 characters.";
        _isLoading = false;
      });
      return;
    }

    // Require at least one uppercase letter and one number
    final passwordPolicy = RegExp(r'(?=.*[A-Z])(?=.*\d)');
    if (!passwordPolicy.hasMatch(password)) {
      setState(() {
        _errorMessage =
            "Password must contain at least one uppercase letter and one number.";
        _isLoading = false;
      });
      return;
    }

    if (password != confirmPassword) {
      setState(() {
        _errorMessage = "Passwords do not match.";
        _isLoading = false;
      });
      return;
    }

    if (matricId.isEmpty) {
      setState(() {
        _errorMessage = "Matric ID cannot be empty.";
        _isLoading = false;
      });
      return;
    }

    // Matric ID must contain numbers only.
    final matricIdRegex = RegExp(r'^\d+$');
    if (!matricIdRegex.hasMatch(matricId)) {
      setState(() {
        _errorMessage = "Matric ID only accepts numbers.";
        _isLoading = false;
      });
      return;
    }

    try {
      User? user =
          await _authService.registerWithEmailAndPassword(email, password);
      if (user != null) {
        // Check matric ID uniqueness AFTER auth so Firestore rules allow the read
        final isUnique = await _isMatricIdUnique(matricId);
        if (!isUnique) {
          // Rollback: delete the just-created auth user to keep things clean
          await _deleteAuthUserOnFailure(user);
          setState(() {
            _errorMessage = "Matric ID already exists.";
            _isLoading = false;
          });
          return;
        }

        // Save additional user data to Firestore
        await _firestore.collection('users').doc(user.uid).set({
          'name': name,
          'matricId': matricId,
          'email': email,
          'createdAt': Timestamp.now(),
        });

        await _authService.sendEmailVerification(user);

        if (!mounted) return;

        // Keep the new account out of the signed-in flow until the email is verified.
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => VerifyEmailScreen(email: email),
          ),
        );
      }
    } catch (error) {
      // Fix #2: Properly cast FirebaseAuthException for clear error messages
      setState(() {
        if (error is FirebaseAuthException) {
          String message;
          switch (error.code) {
            case 'email-already-in-use':
              message = 'An account with this email already exists.';
              break;
            case 'invalid-email':
              message = 'Invalid email address.';
              break;
            case 'weak-password':
              message = 'Password is too weak.';
              break;
            default:
              message =
                  error.message ?? 'Authentication failed. Please try again.';
          }
          _errorMessage = message;
        } else {
          _errorMessage = error.toString();
        }
      });
    } finally {
      setState(() {
        _isLoading = false; // Hide loading indicator
      });
    }
  }

  void _navigateToLogin() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => LoginScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Background
          Container(
            decoration: BoxDecoration(
              image: DecorationImage(
                image: AssetImage('lib/src/images/jungle_background2.png'),
                fit: BoxFit.cover,
              ),
            ),
          ),
          // Semi-transparent overlay
          Container(color: Colors.black.withOpacity(0.3)),
          // Form
          Center(
            child: SingleChildScrollView(
              child: Padding(
                padding: EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Join us now!',
                      style: GoogleFonts.adventPro(
                        textStyle: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      textAlign: TextAlign.center,
                    ),
                    SizedBox(height: 20),
                    TextField(
                      controller: _nameController,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: Colors.white.withOpacity(0.8),
                        labelText: 'Full Name',
                        prefixIcon: Icon(Icons.person, color: Colors.brown),
                        border: OutlineInputBorder(),
                      ),
                    ),
                    SizedBox(height: 10),
                    TextField(
                      controller: _matricIdController,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: Colors.white.withOpacity(0.8),
                        labelText: 'Matric ID',
                        prefixIcon: Icon(Icons.school, color: Colors.brown),
                        border: OutlineInputBorder(),
                      ),
                    ),
                    SizedBox(height: 10),
                    TextField(
                      controller: _emailController,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: Colors.white.withOpacity(0.8),
                        labelText: 'E-mail',
                        prefixIcon: Icon(Icons.email, color: Colors.brown),
                        border: OutlineInputBorder(),
                      ),
                    ),
                    SizedBox(height: 10),
                    TextField(
                      controller: _passwordController,
                      obscureText: _isPasswordHidden,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: Colors.white.withOpacity(0.8),
                        labelText: 'Password',
                        prefixIcon: Icon(Icons.lock, color: Colors.brown),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _isPasswordHidden
                                ? Icons.visibility
                                : Icons.visibility_off,
                            color: Colors.brown,
                          ),
                          onPressed: () {
                            setState(() {
                              _isPasswordHidden = !_isPasswordHidden;
                            });
                          },
                        ),
                        border: OutlineInputBorder(),
                      ),
                    ),
                    SizedBox(height: 10),
                    TextField(
                      controller: _confirmPasswordController,
                      obscureText: _isConfirmPasswordHidden,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: Colors.white.withOpacity(0.8),
                        labelText: 'Confirm Password',
                        prefixIcon: Icon(Icons.lock, color: Colors.brown),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _isConfirmPasswordHidden
                                ? Icons.visibility
                                : Icons.visibility_off,
                            color: Colors.brown,
                          ),
                          onPressed: () {
                            setState(() {
                              _isConfirmPasswordHidden =
                                  !_isConfirmPasswordHidden;
                            });
                          },
                        ),
                        border: OutlineInputBorder(),
                      ),
                    ),
                    SizedBox(height: 20),
                    if (_isLoading)
                      Center(
                          child: CircularProgressIndicator(color: Colors.white))
                    else
                      ElevatedButton(
                        onPressed: _register,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          padding: EdgeInsets.symmetric(vertical: 16.0),
                        ),
                        child: Text(
                          'Create Account',
                          style: TextStyle(fontSize: 16, color: Colors.white),
                        ),
                      ),
                    SizedBox(height: 20),
                    Center(
                      child: Wrap(
                        children: [
                          Text(
                            'I Already Have an Account ',
                            style: TextStyle(color: Colors.white),
                          ),
                          GestureDetector(
                            onTap: _navigateToLogin,
                            child: Text(
                              'Login',
                              style: TextStyle(
                                color: Colors.orangeAccent,
                                fontWeight: FontWeight.bold,
                                decoration: TextDecoration.underline,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_errorMessage != null) ...[
                      SizedBox(height: 10),
                      Builder(builder: (ctx) {
                        final msg = _errorMessage!;
                        final lower = msg.toLowerCase();
                        final isCentered = lower.contains('unimas') ||
                            lower.contains('full name') ||
                            lower.contains('matric id') ||
                            lower.contains('password') ||
                            lower.contains('account with this email') ||
                            (lower.contains('already') &&
                                lower.contains('email')) ||
                            lower.contains('email already');

                        return Align(
                          alignment: isCentered
                              ? Alignment.center
                              : Alignment.centerLeft,
                          child: Text(
                            msg,
                            textAlign:
                                isCentered ? TextAlign.center : TextAlign.left,
                            style: TextStyle(color: Colors.red),
                          ),
                        );
                      }),
                    ]
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
