import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sentinel_prime/services/sentinel_vpn_service.dart';
import 'package:sentinel_prime/screens/subscription_screen.dart'; // New file

// --- DEFINING OUR PROFESSIONAL COLOR PALETTE & STYLES ---
const Color kBackgroundColor = Color(0xFF0a0a0a);
const Color kSurfaceColor = Color(0xFF1a1a1a);
const Color kTextColor = Colors.white;

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // Define the text styles using our local Poppins font for consistency.
    const titleStyle = TextStyle(
        fontFamily: 'Poppins',
        fontWeight: FontWeight.w600,
        fontSize: 16,
        color: kTextColor);
    final subtitleStyle = TextStyle(
        fontFamily: 'Poppins',
        color: kTextColor.withOpacity(0.7),
        fontSize: 14);
    const iconColor = kTextColor;

    return Scaffold(
      backgroundColor: kBackgroundColor,
      appBar: AppBar(
        title: const Text('Settings',
            style:
                TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600)),
        backgroundColor: kSurfaceColor,
        elevation: 0,
      ),
      body: ListView(
        children: [
          _buildSettingsTile(
            icon: Icons.notifications_outlined,
            iconColor: iconColor,
            title: 'Notifications',
            subtitle: 'Manage threat alerts',
            titleStyle: titleStyle,
            subtitleStyle: subtitleStyle,
          ),
          _buildSettingsTile(
            icon: Icons.list_alt_outlined,
            iconColor: iconColor,
            title: 'Block Lists',
            subtitle: 'Customize your protection rules',
            titleStyle: titleStyle,
            subtitleStyle: subtitleStyle,
          ),
          _buildSettingsTile(
            icon: Icons.account_circle_outlined,
            iconColor: iconColor,
            title: 'Account',
            subtitle: 'Manage your subscription',
            titleStyle: titleStyle,
            subtitleStyle: subtitleStyle,
            onTap: () {
              // --- THIS OPENS THE PAYMENT PAGE ---
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const SubscriptionScreen()),
              );
            },
          ),
          
          _buildSettingsTile(
            icon: Icons.info_outline,
            iconColor: iconColor,
            title: 'About PhySentry',
            subtitle: 'Version 1.0.0',
            titleStyle: titleStyle,
            subtitleStyle: subtitleStyle,
          ),
        ],
      ),
    );
  }

  // Helper widget to build consistent list tiles and reduce code duplication.
  Widget _buildSettingsTile({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required TextStyle titleStyle,
    required TextStyle subtitleStyle,
    VoidCallback? onTap, // <--- ADD THIS LINE
  }) {
    return ListTile(
      leading: Icon(icon, color: iconColor),
      title: Text(title, style: titleStyle),
      subtitle: Text(subtitle, style: subtitleStyle),
      onTap: onTap ?? () {}, // <--- CHANGE THIS LINE
    );
  }
}
