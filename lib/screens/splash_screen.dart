import 'package:flutter/material.dart';
import 'welcome_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {

  // ============================================================
  // ANIMATION CONTROLLERS
  // ============================================================

  late AnimationController _logoController;
  late AnimationController _textController;
  late AnimationController _glowController;

  late Animation<double> _logoFadeAnimation;
  late Animation<double> _logoScaleAnimation;
  late Animation<double> _titleFadeAnimation;
  late Animation<Offset> _titleSlideAnimation;
  late Animation<double> _taglineFadeAnimation;
  late Animation<double> _glowAnimation;

  @override
  void initState() {
    super.initState();

    // ============================================================
    // LOGO ANIMATION (Fade + Scale)
    // ============================================================

    _logoController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    _logoFadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(
      CurvedAnimation(
        parent: _logoController,
        curve: Curves.easeOut,
      ),
    );

    _logoScaleAnimation = Tween<double>(
      begin: 0.5,
      end: 1.0,
    ).animate(
      CurvedAnimation(
        parent: _logoController,
        curve: Curves.elasticOut,
      ),
    );

    // ============================================================
    // TEXT ANIMATION (Fade + Slide)
    // ============================================================

    _textController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );

    _titleFadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(
      CurvedAnimation(
        parent: _textController,
        curve: const Interval(0.0, 0.6, curve: Curves.easeOut),
      ),
    );

    _titleSlideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.4),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _textController,
        curve: const Interval(0.0, 0.6, curve: Curves.easeOut),
      ),
    );

    _taglineFadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(
      CurvedAnimation(
        parent: _textController,
        curve: const Interval(0.4, 1.0, curve: Curves.easeOut),
      ),
    );

    // ============================================================
    // GLOW ANIMATION (Pulse)
    // ============================================================

    _glowController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );

    _glowAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(
      CurvedAnimation(
        parent: _glowController,
        curve: Curves.easeInOut,
      ),
    );

    // ============================================================
    // START ANIMATION SEQUENCE
    // ============================================================

    _startAnimations();
  }

  void _startAnimations() async {

    // Start logo animation
    await Future.delayed(const Duration(milliseconds: 300));
    _logoController.forward();

    // Start glow pulsing
    await Future.delayed(const Duration(milliseconds: 600));
    _glowController.repeat(reverse: true);

    // Start text animations
    await Future.delayed(const Duration(milliseconds: 400));
    _textController.forward();

    // Navigate to Welcome Screen after delay
    await Future.delayed(const Duration(milliseconds: 2200));

    if (mounted) {
      Navigator.pushReplacement(
        context,
        PageRouteBuilder(
          pageBuilder: (context, animation, secondaryAnimation) =>
              const WelcomeScreen(),
          transitionsBuilder:
              (context, animation, secondaryAnimation, child) {
            return FadeTransition(
              opacity: animation,
              child: child,
            );
          },
          transitionDuration: const Duration(milliseconds: 800),
        ),
      );
    }
  }

  @override
  void dispose() {
    _logoController.dispose();
    _textController.dispose();
    _glowController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF06294A),

      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,

          children: [

            // ======================================================
            // ANIMATED LOGO WITH GLOW
            // ======================================================

            AnimatedBuilder(
              animation: Listenable.merge([
                _logoController,
                _glowController,
              ]),

              builder: (context, child) {
                return FadeTransition(
                  opacity: _logoFadeAnimation,

                  child: ScaleTransition(
                    scale: _logoScaleAnimation,

                    child: Container(
                      width: 170,
                      height: 170,

                      decoration: BoxDecoration(
                        shape: BoxShape.circle,

                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFFF2C94C).withOpacity(
                              0.3 * _glowAnimation.value,
                            ),
                            blurRadius: 40 * _glowAnimation.value,
                            spreadRadius: 10 * _glowAnimation.value,
                          ),
                        ],
                      ),

                      child: Image.asset(
                        'Assets/image/logo.png',
                        width: 150,
                        height: 150,
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                );
              },
            ),

            const SizedBox(height: 35),

            // ======================================================
            // ANIMATED TITLE
            // ======================================================

            AnimatedBuilder(
              animation: _textController,

              builder: (context, child) {
                return FadeTransition(
                  opacity: _titleFadeAnimation,

                  child: SlideTransition(
                    position: _titleSlideAnimation,

                    child: const Text(
                      'Law Companion',
                      textAlign: TextAlign.center,

                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ),
                );
              },
            ),

            const SizedBox(height: 12),

            // ======================================================
            // ANIMATED TAGLINE
            // ======================================================

            AnimatedBuilder(
              animation: _textController,

              builder: (context, child) {
                return FadeTransition(
                  opacity: _taglineFadeAnimation,

                  child: const Text(
                    'Your AI Legal Assistant',
                    textAlign: TextAlign.center,

                    style: TextStyle(
                      color: Color(0xFFF2C94C),
                      fontSize: 16,
                      fontWeight: FontWeight.w400,
                      letterSpacing: 0.8,
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
