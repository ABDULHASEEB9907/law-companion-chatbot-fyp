import 'package:flutter/material.dart';

import '../Models/feedback_model.dart';
import '../Services/auth_service.dart';
import '../Services/feedback_service.dart';
import 'login_screen.dart';

class FeedbackScreen extends StatefulWidget {
  const FeedbackScreen({super.key});

  @override
  State<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends State<FeedbackScreen> {
  int selectedRating = 0;
  bool isSubmitting = false;

  final TextEditingController feedbackController = TextEditingController();
  final AuthService _authService = AuthService();
  final FeedbackService _feedbackService = FeedbackService();

  @override
  void dispose() {
    feedbackController.dispose();
    super.dispose();
  }

  Future<void> _submitFeedback() async {
    final message = feedbackController.text.trim();

    if (selectedRating == 0) {
      _showSnackBar('Please select a rating');
      return;
    }

    if (message.isEmpty) {
      _showSnackBar('Please write your feedback');
      return;
    }

    setState(() {
      isSubmitting = true;
    });

    try {
      final user = await _authService.getCurrentUserProfile();
      if (user == null) {
        _showSnackBar('Unable to load your profile. Please log in again.');
        return;
      }

      await _feedbackService.submitFeedback(
        FeedbackModel(
          userId: user.uid,
          userName: user.name,
          userEmail: user.email,
          rating: selectedRating,
          message: message,
        ),
      );

      if (!mounted) return;

      feedbackController.clear();
      setState(() {
        selectedRating = 0;
      });

      _showSnackBar('Thank you for your feedback', isError: false);
    } catch (e) {
      if (!mounted) return;
      _showSnackBar(e.toString().replaceAll(RegExp(r'\[.*\]'), '').trim());
    } finally {
      if (mounted) {
        setState(() {
          isSubmitting = false;
        });
      }
    }
  }

  void _showSnackBar(String message, {bool isError = true}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.redAccent : Colors.green,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_authService.currentUserId == null) {
      return SafeArea(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.account_circle, size: 80, color: Colors.white54),
              const SizedBox(height: 16),
              const Text(
                'Please login to submit feedback',
                style: TextStyle(color: Colors.white, fontSize: 18),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(builder: (context) => const LoginScreen()),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFF2C94C),
                  foregroundColor: const Color(0xFF06294A),
                ),
                child: const Text('Login'),
              ),
            ],
          ),
        ),
      );
    }

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 20,
        ),
        child: Column(
          children: [
            Container(
              width: 85,
              height: 85,
              decoration: const BoxDecoration(
                color: Color(0xFFF2C94C),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.balance,
                color: Color(0xFF06294A),
                size: 45,
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'We Value Your Feedback',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Help us improve your Law Companion experience.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white70,
                fontSize: 14,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 30),
            const Text(
              'How would you rate your experience?',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 15),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                5,
                (index) {
                  final starNumber = index + 1;

                  return IconButton(
                    onPressed: isSubmitting
                        ? null
                        : () {
                            setState(() {
                              selectedRating = starNumber;
                            });
                          },
                    icon: Icon(
                      starNumber <= selectedRating
                          ? Icons.star
                          : Icons.star_border,
                      color: const Color(0xFFF2C94C),
                      size: 40,
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 25),
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Your Feedback',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: feedbackController,
              enabled: !isSubmitting,
              maxLines: 6,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
              ),
              decoration: InputDecoration(
                hintText: 'Write your feedback or suggestions here...',
                hintStyle: const TextStyle(
                  color: Colors.white54,
                  fontSize: 13,
                ),
                filled: true,
                fillColor: const Color(0xFF0D385E),
                contentPadding: const EdgeInsets.all(16),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(15),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(15),
                  borderSide: const BorderSide(
                    color: Colors.white10,
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(15),
                  borderSide: const BorderSide(
                    color: Color(0xFFF2C94C),
                    width: 1.5,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 25),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: isSubmitting ? null : _submitFeedback,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFF2C94C),
                  foregroundColor: const Color(0xFF06294A),
                  disabledBackgroundColor:
                      const Color(0xFFF2C94C).withOpacity(0.5),
                  disabledForegroundColor:
                      const Color(0xFF06294A).withOpacity(0.5),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: isSubmitting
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
                        'Submit Feedback',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
