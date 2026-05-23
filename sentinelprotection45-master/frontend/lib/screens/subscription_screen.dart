import 'package:provider/provider.dart';
import 'package:flutter/material.dart';
import 'package:sentinel_prime/services/sentinel_vpn_service.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:firebase_auth/firebase_auth.dart';

class SubscriptionScreen extends StatelessWidget {
  const SubscriptionScreen({Key? key}) : super(key: key);

  // Helper function to show a professional success message
  void _showSuccess(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content:
            Text(message, style: const TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.green,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Standardizing colors to match your professional BlackNavy theme
    const Color bgNavy = Color(0xFF0B1120);
    const Color primaryPurple = Color(0xFF4C3EE8);

    // Accessing your VPN Service logic
    final vpnService = Provider.of<SentinelVpnService>(context);

    return Scaffold(
      backgroundColor: bgNavy,
      appBar: AppBar(
        backgroundColor: bgNavy,
        elevation: 0,
        title: const Text("Manage Protection Plan",
            style:
                TextStyle(fontWeight: FontWeight.bold, fontFamily: 'Poppins')),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // --- 1. CURRENT STATUS CARD ---
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [primaryPurple, Color(0xFF6366F1)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: primaryPurple.withOpacity(0.3),
                    blurRadius: 15,
                    offset: const Offset(0, 5),
                  )
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                          vpnService.isPremium
                              ? "PREMIUM UNLIMITED"
                              : "FREE AGENT STATUS",
                          style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 16)),
                      const SizedBox(height: 5),
                      Text(
                          vpnService.isPremium
                              ? "Active: All threats blocked automatically"
                              : "${vpnService.credits} Protection Credits Remaining",
                          style: const TextStyle(
                              color: Colors.white70, fontSize: 12)),
                    ],
                  ),
                  const Icon(Icons.verified_user,
                      color: Colors.white, size: 40),
                ],
              ),
            ),

            const SizedBox(height: 40),
            const Text("PAY-AS-YOU-GO (CREDITS)",
                style: TextStyle(
                    color: Colors.white70,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2)),
            const SizedBox(height: 15),

            // --- 2. CREDIT PACKS ---
            _buildPricingCard(
              context,
              title: "Basic Shield Pack",
              amount: "100 Credits",
              price: "\$1.99",
              onTap: () {
                // Correctly updates the service credits
                vpnService.updateCredits(100);
                _showSuccess(context, "100 Credits successfully added.");
              },
            ),
            _buildPricingCard(
              context,
              title: "Guardian Pack",
              amount: "500 Credits",
              price: "\$4.99",
              onTap: () {
                vpnService.updateCredits(500);
                _showSuccess(context, "500 Credits successfully added.");
              },
            ),

            const SizedBox(height: 40),
            const Text("SUBSCRIPTION (UNLIMITED)",
                style: TextStyle(
                    color: Colors.white70,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2)),
            const SizedBox(height: 15),

            // --- 3. PREMIUM SUBSCRIPTION ---
            _buildPricingCard(
              context,
              title: "Monthly Unlimited",
              amount: "No credits required. Full AI protection.",
              price: "\$4.99 / mo",
              isPremium: true,
              onTap: () {
                // Correctly toggles the Premium status
                vpnService.updateCredits(0, makePremium: true);
                _showSuccess(context, "Premium Protection Activated!");
              },
            ),

            const SizedBox(height: 40),
            Center(
              child: Column(
                children: [
                  Icon(Icons.lock_outline,
                      color: Colors.white.withValues(alpha: 0.2), size: 20),
                  const SizedBox(height: 10),
                  Text(
                    "Payments secured by Apple Pay, Google Pay & Stripe",
                    style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.3),
                        fontSize: 11),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // REUSABLE CARD COMPONENT
  Widget _buildPricingCard(BuildContext context,
      {required String title,
      required String amount,
      required String price,
      required VoidCallback onTap,
      bool isPremium = false}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF151E32),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isPremium
              ? const Color(0xFF4C3EE8)
              : Colors.white
                  .withOpacity(0.05), // FIX: Changed withValues to withOpacity
          width: isPremium ? 2 : 1,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16)),
                const SizedBox(height: 4),
                Text(amount,
                    style: TextStyle(
                        color: Colors.white.withOpacity(
                            0.5), // FIX: Changed withValues to withOpacity
                        fontSize: 13)),
              ],
            ),
          ),
          ElevatedButton(
            onPressed: () {
              // 1. Get user email
              final String userEmail =
                  FirebaseAuth.instance.currentUser?.email ?? "unknown-user";

              // 2. Launch your LOCAL Python Backend URL (Using localhost for ADB reverse)
              _launchURL("http://localhost:8080/checkout?user=$userEmail");

              _showSuccess(context, "Opening Secure Web Portal...");
            },
            child: Text(price),
          )
        ],
      ),
    );
  }

  void _showPaymentSelector(BuildContext context, String title, String amount,
      String price, bool isPremium) {
    final vpnService = Provider.of<SentinelVpnService>(context, listen: false);

    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF151E32),
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(25))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("SECURE CHECKOUT: $title",
                style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16)),
            const SizedBox(height: 5),
            Text("Price: $price",
                style: const TextStyle(color: Colors.white54, fontSize: 13)),
            const SizedBox(height: 25),

            // --- OPTION A: GOOGLE/APPLE PAY ---
            _buildPaymentOption(
              icon: Icons.contactless_outlined,
              title: "Google / Apple Pay",
              subtitle: "Instant & Secure (Biometric)",
              onTap: () {
                Navigator.pop(ctx);
                // PROACTIVE: Launch local payment path
                _launchURL("http://localhost:8080/pay/google-pay");

                vpnService.updateCredits(isPremium ? 0 : 100,
                    makePremium: isPremium);
              },
            ),
            const SizedBox(height: 15),

            // --- OPTION B: STRIPE (CREDIT CARD) ---
            _buildPaymentOption(
              icon: Icons.credit_card_outlined,
              title: "Credit / Debit Card",
              subtitle: "Powered by Stripe (Visa/Mastercard)",
              onTap: () {
                Navigator.pop(ctx);
                // PROACTIVE: Launch local payment path
                final String email =
                    FirebaseAuth.instance.currentUser?.email ?? "agent";
                _launchURL("http://localhost:8080/pay/stripe?email=$email");

                vpnService.updateCredits(isPremium ? 0 : 100,
                    makePremium: isPremium);
              },
            ),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  // Helper for the selection tiles
  Widget _buildPaymentOption(
      {required IconData icon,
      required String title,
      required String subtitle,
      required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(15),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          border: Border.all(
              color: Colors.white
                  .withOpacity(0.05)), // FIX: Changed withValues to withOpacity
          borderRadius: BorderRadius.circular(15),
        ),
        child: Row(
          children: [
            Icon(icon, color: const Color(0xFF4C3EE8), size: 28),
            const SizedBox(width: 15),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.bold)),
                  Text(subtitle,
                      style:
                          const TextStyle(color: Colors.white38, fontSize: 11)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: Colors.white24),
          ],
        ),
      ),
    );
  }

  // UPDATED URL LAUNCHER (With Error Handling)
  Future<void> _launchURL(String url) async {
    try {
      final Uri uri = Uri.parse(url);

      // CRITICAL FIX: Use inAppBrowserView
      // This prevents your Huawei phone from killing the app memory!
      if (!await launchUrl(
        uri,
        mode: LaunchMode.inAppBrowserView,
      )) {
        print("Could not launch $url");
      }
    } catch (e) {
      print("Payment Launch Error: $e");
    }
  }
}
