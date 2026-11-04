import 'package:flutter/material.dart';

import 'profile_screen.dart';
import 'feedback_screen.dart';
import 'chatbot_screen.dart';
import 'resources_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int selectedIndex = 0;

  // ============================================================
  // BOTTOM NAVIGATION
  // ============================================================

  void onItemTapped(int index) {
    setState(() {
      selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF06294A),

      // ========================================================
      // APP BAR
      // ========================================================

      appBar: AppBar(
        backgroundColor: const Color(0xFF06294A),
        elevation: 0,

        title: Text(
          selectedIndex == 2
              ? 'Profile'
              : selectedIndex == 1
                  ? 'Feedback'
                  : 'Law Companion',

          style: const TextStyle(
            color: Colors.white,
            fontSize: 21,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),

      // ========================================================
      // BODY
      // ========================================================

      body: _getSelectedScreen(),

      // ========================================================
      // BOTTOM NAVIGATION BAR
      // ========================================================

      bottomNavigationBar: BottomNavigationBar(
        currentIndex: selectedIndex,

        onTap: onItemTapped,

        type: BottomNavigationBarType.fixed,

        backgroundColor: const Color(0xFF0D385E),

        selectedItemColor: const Color(0xFFF2C94C),

        unselectedItemColor: Colors.white60,

        selectedFontSize: 12,

        unselectedFontSize: 12,

        elevation: 8,

        items: const [

          // ====================================================
          // CHAT
          // ====================================================

          BottomNavigationBarItem(
            icon: Icon(Icons.chat_bubble_outline),
            activeIcon: Icon(Icons.chat_bubble),
            label: 'Chat',
          ),

          // ====================================================
          // FEEDBACK
          // ====================================================

          BottomNavigationBarItem(
            icon: Icon(Icons.star_outline),
            activeIcon: Icon(Icons.star),
            label: 'Feedback',
          ),

          // ====================================================
          // PROFILE
          // ====================================================

          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            activeIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }

  // ============================================================
  // SELECT SCREEN
  // ============================================================

  Widget _getSelectedScreen() {
    switch (selectedIndex) {
      case 0:
        return _buildHomeBody();
      case 1:
        return const FeedbackScreen();
      case 2:
        return const ProfileScreen();
      default:
        return _buildHomeBody();
    }
  }

  // ============================================================
  // HOME / CHAT BODY
  // ============================================================

  Widget _buildHomeBody() {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 15,
        ),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [

            const SizedBox(height: 10),

            // ==================================================
            // APP LOGO
            // ==================================================

            Center(
              child: Image.asset(
                'Assets/image/logo.png',
                width: 80,
                height: 80,
                fit: BoxFit.contain,
              ),
            ),

            const SizedBox(height: 15),

            // ==================================================
            // WELCOME TEXT
            // ==================================================

            const Center(
              child: Text(
                'Welcome to Law Companion',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 25,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),

            const SizedBox(height: 8),

            const Center(
              child: Text(
                'Your AI Legal Assistant',
                style: TextStyle(
                  color: Color(0xFFF2C94C),
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),

            const SizedBox(height: 6),

            const Center(
              child: Text(
                'Get quick and easy access to Pakistani legal\ninformation powered by AI.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white60,
                  fontSize: 12,
                  height: 1.4,
                ),
              ),
            ),

            const SizedBox(height: 30),

            // ==================================================
            // QUICK ACCESS LABEL
            // ==================================================

            const Text(
              'Quick Access',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),

            const SizedBox(height: 15),

            // ==================================================
            // TWO CARDS
            // ==================================================

            Row(
              children: [

                // =================================================
                // LEGAL CHAT
                // =================================================

                Expanded(
                  child: _buildFeatureCard(
                    icon: Icons.chat_bubble_outline,
                    title: 'Legal Chat',
                    subtitle: 'Chat with your AI legal assistant',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const ChatbotScreen(),
                        ),
                      );
                    },
                  ),
                ),

                const SizedBox(width: 16),

                // =================================================
                // RESOURCES
                // =================================================

                Expanded(
                  child: _buildFeatureCard(
                    icon: Icons.menu_book_outlined,
                    title: 'Resources',
                    subtitle: 'Explore legal resources',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const ResourcesScreen(),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),

            const SizedBox(height: 25),

            // ==================================================
            // INFO SECTION
            // ==================================================

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: const Color(0xFF0D385E),
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: Colors.white10),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.info_outline,
                    color: Color(0xFFF2C94C),
                    size: 24,
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Law Companion provides AI-powered legal guidance for Pakistani laws. Always consult a qualified lawyer for legal decisions.',
                      style: TextStyle(
                        color: Colors.white60,
                        fontSize: 12,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 15),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // FEATURE CARD
  // ============================================================

  Widget _buildFeatureCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        height: 190,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: const Color(0xFF0D385E),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.white10, width: 1),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.15),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                color: const Color(0xFFF2C94C).withOpacity(0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: const Color(0xFFF2C94C), size: 30),
            ),
            const SizedBox(height: 15),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 7),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white60, fontSize: 11, height: 1.3),
            ),
          ],
        ),
      ),
    );
  }
}