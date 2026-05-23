import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart'; // REQUIRED TO SAVE STATE
import 'package:sentinel_prime/screens/home_screen.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({Key? key}) : super(key: key);

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  // --- UPDATED: SAVES STATUS AND GOES TO HOME ---
  void _nextPage() async {
    if (_currentPage < 2) {
      _pageController.nextPage(
          duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
    } else {
      // 1. Save that the user has completed the setup
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('first_time', false);

      // 2. Setup Complete! Go to Dashboard (HomeScreen)
      if (!mounted) return;
      Navigator.pushReplacement(
          context, MaterialPageRoute(builder: (_) => const HomeScreen()));
    }
  }

  @override
  Widget build(BuildContext context) {
    const Color bgNavy = Color(0xFF0B1120);
    const Color primaryPurple = Color(0xFF4C3EE8);

    return Scaffold(
      backgroundColor: bgNavy,
      body: SafeArea(
        child: Column(
          children: [
            // Top Progress Indicator
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text("Setup Guide",
                      style: TextStyle(
                          color: Colors.white.withOpacity(0.5),
                          fontWeight: FontWeight.bold)),
                  Text("${_currentPage + 1} / 3",
                      style: const TextStyle(
                          color: primaryPurple, fontWeight: FontWeight.bold)),
                ],
              ),
            ),

            // Main Content Pages
            Expanded(
              child: PageView(
                controller: _pageController,
                onPageChanged: (index) => setState(() => _currentPage = index),
                physics:
                    const NeverScrollableScrollPhysics(), // Force them to click the button
                children: [
                  _buildPage(
                    icon: Icons.shield_moon,
                    title: "Proactive Defense",
                    description:
                        "Unlike normal antiviruses, PhySentry analyzes threats in real-time before they reach your device using Quantum Intel Core.",
                  ),
                  _buildPage(
                    icon: Icons.vpn_lock,
                    title: "Enable Secure Tunnel",
                    description:
                        "To block phishing links automatically, we need permission to setup a local VPN tunnel. This never tracks your data.",
                    isActionPage: true,
                  ),
                  _buildPage(
                    icon: Icons.notifications_active,
                    title: "Threat Alerts",
                    description:
                        "Enable notifications so we can warn you instantly if someone attempts to compromise your accounts.",
                  ),
                ],
              ),
            ),

            // Bottom Navigation
            Padding(
              padding: const EdgeInsets.all(24.0),
              child: ElevatedButton(
                onPressed: _nextPage,
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryPurple,
                  minimumSize: const Size(double.infinity, 55),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30)),
                ),
                child: Text(
                  _currentPage == 2 ? "ACTIVATE SHIELD & ENTER" : "CONTINUE",
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.0),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPage(
      {required IconData icon,
      required String title,
      required String description,
      bool isActionPage = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 30),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(30),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF4C3EE8).withOpacity(0.1),
              border: Border.all(
                  color: const Color(0xFF4C3EE8).withOpacity(0.5), width: 2),
            ),
            child: Icon(icon, size: 80, color: const Color(0xFF4C3EE8)),
          ),
          const SizedBox(height: 40),
          Text(title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 26,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 15),
          Text(description,
              textAlign: TextAlign.center,
              style: TextStyle(
                  color: Colors.grey[400], fontSize: 15, height: 1.5)),
          if (isActionPage) ...[
            const SizedBox(height: 30),
            OutlinedButton.icon(
              onPressed: () {
                // Future: Trigger VPN permission dialog here
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                    content: Text("Permissions granted.",
                        style: TextStyle(color: Colors.white)),
                    backgroundColor: Colors.green));
              },
              icon: const Icon(Icons.check_circle_outline,
                  color: Colors.greenAccent),
              label: const Text("GRANT PERMISSION",
                  style: TextStyle(color: Colors.white)),
              style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Colors.greenAccent)),
            )
          ]
        ],
      ),
    );
  }
}
