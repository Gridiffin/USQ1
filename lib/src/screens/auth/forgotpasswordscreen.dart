import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart'; // For themed fonts
import 'package:firebase_auth/firebase_auth.dart';
import '../../services/authservice.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  _ForgotPasswordScreenState createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _emailController = TextEditingController();
  final AuthService _authService = AuthService();
  String? _message;
  bool _isLoading = false;

  void _resetPassword() async {
    setState(() {
      _message = null;
      _isLoading = true;
    });

    final email = _emailController.text.trim().toLowerCase();
    if (email.isEmpty) {
      setState(() {
        _message = 'Please enter your email address.';
        _isLoading = false;
      });
      return;
    }

    try {
      await _authService.sendPasswordResetEmail(email);
      setState(() {
        _message =
            'Password reset email has been sent. Please check your inbox and spam folder.';
      });
    } on FirebaseAuthException catch (error) {
      setState(() {
        switch (error.code) {
          case 'invalid-email':
            _message = 'Please enter a valid email address.';
            break;
          case 'user-not-found':
            _message = 'No account was found for that email address.';
            break;
          default:
            _message = error.message ?? 'Failed to send reset email.';
        }
      });
    } catch (error) {
      setState(() {
        _message = 'Failed to send reset email. Please try again.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Container(
            decoration: BoxDecoration(
              image: DecorationImage(
                image: AssetImage(
                    'lib/src/images/jungle_background2.png'), // Add a jungle-themed background image
                fit: BoxFit.cover,
              ),
            ),
          ),
          Container(
            color:
                Colors.black.withOpacity(0.3), // Add semi-transparent overlay
          ),
          Center(
            child: SingleChildScrollView(
              child: Padding(
                padding: EdgeInsets.all(16.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Forgot Password',
                      style: GoogleFonts.adventPro(
                        textStyle: TextStyle(
                          fontSize: 28.0,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      textAlign: TextAlign.center,
                    ),
                    SizedBox(height: 30),
                    TextField(
                      controller: _emailController,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: Colors.white.withOpacity(0.8),
                        prefixIcon: Icon(Icons.email, color: Colors.brown),
                        hintText: 'Enter your email',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8.0),
                        ),
                      ),
                    ),
                    SizedBox(height: 20),
                    ElevatedButton(
                      onPressed: _isLoading ? null : _resetPassword,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        padding: EdgeInsets.symmetric(vertical: 16.0),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8.0),
                        ),
                      ),
                      child: Text(
                        _isLoading ? 'Sending...' : 'Send Reset Email',
                        style: TextStyle(
                          fontSize: 16.0,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    if (_message != null) ...[
                      SizedBox(height: 10),
                      Text(
                        _message!,
                        style: TextStyle(
                          color: _message!.contains("error")
                              ? Colors.red
                              : Colors.green,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                    SizedBox(height: 20),
                    GestureDetector(
                      onTap: () {
                        Navigator.pop(context);
                      },
                      child: Text.rich(
                        TextSpan(
                          text: 'Remember your password? ',
                          style: TextStyle(color: Colors.white),
                          children: [
                            TextSpan(
                              text: 'Back to Login',
                              style: TextStyle(
                                color: Colors.orangeAccent,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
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



