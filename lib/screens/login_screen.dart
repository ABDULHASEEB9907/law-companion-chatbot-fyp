import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../Admin/screens/admin_screen.dart';
import '../Models/user_model.dart';
import '../Services/auth_service.dart';
import 'forgot_password_screen.dart';
import 'home_screen.dart';
import 'signup_screen.dart';

class LoginScreen extends StatefulWidget {
  final AuthService? authService;
  const LoginScreen({super.key, this.authService});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();

  bool isPasswordVisible = false;
  bool isLoading = false;

  late final AuthService _authService = widget.authService ?? AuthService();

  static final RegExp _emailRegex = RegExp(
    r'^[a-zA-Z0-9.!#$%&’*+/=?^_`{|}~-]+@[a-zA-Z0-9-]+(?:\.[a-zA-Z0-9-]+)+$',
  );

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  // ============================================================
  // VALIDATION & FIREBASE LOGIN
  // ============================================================

  void login() async {
    final email = emailController.text.trim();
    final password = passwordController.text;

    if (email.isEmpty) {
      _showSnackBar('Please enter your email');
      return;
    }

    if (!_emailRegex.hasMatch(email)) {
      _showSnackBar('Please enter a valid email address');
      return;
    }

    if (password.isEmpty) {
      _showSnackBar('Please enter your password');
      return;
    }

    if (password.length < 6) {
      _showSnackBar('Password must be at least 6 characters');
      return;
    }

    setState(() {
      isLoading = true;
    });

    try {
      final credential = await _authService.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      final user = credential.user;
      if (user != null) {
        UserModel? userData;
        try {
          userData = await _authService.getUserData(user.uid);
        } catch (_) {}

        // Fallback heal: if Firestore document does not exist yet, create default
        if (userData == null) {
          final defaultUser = UserModel(
            uid: user.uid,
            name: user.displayName?.isNotEmpty == true
                ? user.displayName!
                : (user.email?.split('@').first ?? 'User'),
            email: user.email ?? email,
            isAdmin: false,
            isBlocked: false,
          );

          try {
            await FirebaseFirestore.instance
                .collection('users')
                .doc(user.uid)
                .set(defaultUser.toMap());
            userData = defaultUser;
          } catch (_) {
            userData = defaultUser;
          }
        }

        if (userData.isBlocked) {
          await _authService.signOut();
          if (mounted) {
            _showSnackBar(
              'This account has been blocked. Contact an administrator.',
            );
          }
          return;
        }

        if (mounted) {
          _showSnackBar('Logged in successfully!', isError: false);
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) =>
                  userData!.isAdmin ? const AdminScreen() : const HomeScreen(),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        _showSnackBar(AuthService.getAuthErrorMessage(e));
      }
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  // ============================================================
  // GOOGLE LOGIN
  // ============================================================

  void loginWithGoogle() async {
    setState(() {
      isLoading = true;
    });

    try {
      final credential = await _authService.signInWithGoogle();

      if (credential == null) {
        // User canceled sign-in
        if (mounted) {
          setState(() {
            isLoading = false;
          });
        }
        return;
      }

      final user = credential.user;
      if (user != null) {
        final userData = await _authService.getUserData(user.uid);
        if (userData != null) {
          if (userData.isBlocked) {
            await _authService.signOut();
            if (mounted) {
              _showSnackBar(
                'This account has been blocked. Contact an administrator.',
              );
            }
            return;
          }

          if (mounted) {
            _showSnackBar('Logged in successfully!', isError: false);
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) =>
                    userData.isAdmin ? const AdminScreen() : const HomeScreen(),
              ),
            );
          }
        } else {
          // If no doc returned, default navigate to HomeScreen
          if (mounted) {
            _showSnackBar('Logged in successfully!', isError: false);
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => const HomeScreen(),
              ),
            );
          }
        }
      }
    } catch (e) {
      if (mounted) {
        _showSnackBar(AuthService.getAuthErrorMessage(e));
      }
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  void _showSnackBar(String message, {bool isError = true}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? Colors.redAccent : Colors.green,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 3),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF06294A),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 45),

              // ==================================================
              // LOGO
              // ==================================================
              Center(
                child: Image.asset(
                  'Assets/image/logo.png',
                  width: 110,
                  height: 110,
                  fit: BoxFit.contain,
                ),
              ),

              const SizedBox(height: 20),

              // ==================================================
              // WELCOME
              // ==================================================
              const Center(
                child: Text(
                  'Welcome',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 30,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),

              const SizedBox(height: 8),

              const Center(
                child: Text(
                  'Login to your Law Companion account',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                  ),
                ),
              ),

              const SizedBox(height: 35),

              // ==================================================
              // EMAIL
              // ==================================================
              const Text(
                'Email',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),

              const SizedBox(height: 8),

              TextField(
                controller: emailController,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.email],
                enabled: !isLoading,
                style: const TextStyle(
                  color: Colors.white,
                ),
                decoration: inputDecoration(
                  'Enter your email',
                  Icons.email_outlined,
                ),
              ),

              const SizedBox(height: 20),

              // ==================================================
              // PASSWORD
              // ==================================================
              const Text(
                'Password',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),

              const SizedBox(height: 8),

              TextField(
                controller: passwordController,
                obscureText: !isPasswordVisible,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.password],
                enabled: !isLoading,
                onSubmitted: (_) {
                  if (!isLoading) {
                    login();
                  }
                },
                style: const TextStyle(
                  color: Colors.white,
                ),
                decoration: inputDecoration(
                  'Enter your password',
                  Icons.lock_outline,
                ).copyWith(
                  suffixIcon: IconButton(
                    tooltip: isPasswordVisible ? 'Hide password' : 'Show password',
                    onPressed: () {
                      setState(() {
                        isPasswordVisible = !isPasswordVisible;
                      });
                    },
                    icon: Icon(
                      isPasswordVisible
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      color: const Color(0xFFF2C94C),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 8),

              // ==================================================
              // FORGOT PASSWORD
              // ==================================================
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: isLoading
                      ? null
                      : () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) =>
                                  const ForgotPasswordScreen(),
                            ),
                          );
                        },
                  child: const Text(
                    'Forgot Password?',
                    style: TextStyle(
                      color: Color(0xFFF2C94C),
                      fontSize: 14,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 15),

              // ==================================================
              // LOGIN BUTTON
              // ==================================================
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: isLoading ? null : login,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFF2C94C),
                    foregroundColor: const Color(0xFF06294A),
                    disabledBackgroundColor:
                        const Color(0xFFF2C94C).withValues(alpha: 0.5),
                    disabledForegroundColor:
                        const Color(0xFF06294A).withValues(alpha: 0.5),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(28),
                    ),
                  ),
                  child: isLoading
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              Color(0xFF06294A),
                            ),
                          ),
                        )
                      : const Text(
                          'Login',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
              ),

              const SizedBox(height: 15),

              // ==================================================
              // GOOGLE SIGN IN BUTTON
              // ==================================================
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: isLoading ? null : loginWithGoogle,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: const Color(0xFF06294A),
                    disabledBackgroundColor:
                        Colors.white.withValues(alpha: 0.5),
                    disabledForegroundColor:
                        const Color(0xFF06294A).withValues(alpha: 0.5),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(28),
                    ),
                  ),
                  child: isLoading
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              Color(0xFF06294A),
                            ),
                          ),
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Image.asset(
                              'Assets/image/google.png',
                              width: 24,
                              height: 24,
                            ),
                            const SizedBox(width: 12),
                            const Text(
                              'Sign in with Google',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                ),
              ),

              const SizedBox(height: 25),

              // ==================================================
              // SIGN UP
              // ==================================================
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    "Don't have an account? ",
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 14,
                    ),
                  ),
                  TextButton(
                    onPressed: isLoading
                        ? null
                        : () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const SignupScreen(),
                              ),
                            );
                          },
                    child: const Text(
                      'Sign Up',
                      style: TextStyle(
                        color: Color(0xFFF2C94C),
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 25),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // INPUT DECORATION
  // ============================================================
  InputDecoration inputDecoration(
    String hint,
    IconData icon,
  ) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(
        color: Colors.white54,
      ),
      prefixIcon: Icon(
        icon,
        color: const Color(0xFFF2C94C),
      ),
      filled: true,
      fillColor: const Color(0xFF0D385E),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(
          color: Color(0xFFF2C94C),
          width: 1.5,
        ),
      ),
    );
  }
}
