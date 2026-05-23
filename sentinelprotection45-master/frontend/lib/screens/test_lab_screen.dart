import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sentinel_prime/services/sentinel_vpn_service.dart';

// Constants from home_screen.dart (MUST be defined here for a stateful widget)
const Color kPrimaryBrandColor = Color(0xFF00A8E8);
const Color kSurfaceColor = Color(0xFF1a1a1a);
const Color kTextColor = Colors.white;
const Color kSuccessColor = Color(0xFF2ecc71); // Green
const Color kDangerColor = Color(0xFFe74c3c); // Red

class TestLabScreen extends StatefulWidget {
  const TestLabScreen({Key? key}) : super(key: key);

  @override
  State<TestLabScreen> createState() => _TestLabScreenState();
}

class _TestLabScreenState extends State<TestLabScreen> {
  final TextEditingController _urlController = TextEditingController();

  // STATE: Tracks the color and message of the last test
  String _lastStatusMessage = "Ready to test a URL.";
  Color _lastStatusColor = kTextColor.withOpacity(0.7);

  void _runTest(BuildContext context) async {
    final url = _urlController.text.trim();
    if (url.isEmpty) {
      setState(() {
        _lastStatusMessage = "Please enter a URL to test.";
        _lastStatusColor = Colors.orange;
      });
      return;
    }

    final service = context.read<SentinelVpnService>();

    // Set pending state
    setState(() {
      _lastStatusMessage = "Analyzing '$url'...";
      _lastStatusColor = kPrimaryBrandColor;
    });

    // Handle the 'SAFE' keyword for the Green Shield demo
    final testUrl = (url.toLowerCase() == "safe")
        ? "https://www.official-safe-site.com"
        : url;

    // Get the full status string back (e.g., 'safe', 'phishing', 'network_error')
    final statusResult = await service.simulateManualTest(testUrl, context);

    setState(() {
      _lastStatusMessage = "VERDICT: $statusResult.";

      if (statusResult == 'phishing' || statusResult == 'suspicious') {
        _lastStatusColor = kDangerColor; // RED
      } else if (statusResult == 'safe') {
        _lastStatusColor = kSuccessColor; // GREEN
      } else {
        // Includes 'network_error' or any unhandled API error
        _lastStatusColor = Colors.orange; // YELLOW/ORANGE
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "PhySentry Lab : Test Suspicious Links",
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: kPrimaryBrandColor,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            "Enter a suspicious URL you received to test if you can visit the site.",
            style: TextStyle(color: kTextColor.withOpacity(0.7)),
          ),
          const SizedBox(height: 30),

          TextField(
            controller: _urlController,
            decoration: InputDecoration(
              labelText: 'Enter URL',
              hintText: 'e.g., http://real-phishing-site.com/login',
              labelStyle: TextStyle(color: kTextColor.withOpacity(0.8)),
              fillColor: kSurfaceColor,
              filled: true,
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
            style: const TextStyle(color: kTextColor),
          ),
          const SizedBox(height: 20),

          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => _runTest(context),
              icon: const Icon(Icons.security),
              label: const Text('Analyze Link', style: TextStyle(fontSize: 16)),
              style: ElevatedButton.styleFrom(
                backgroundColor: kPrimaryBrandColor,
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
          const SizedBox(height: 30),

          // --- THE VISUAL FEEDBACK CARD (The Green/Red Indicator) ---
          Container(
            padding: const EdgeInsets.all(15),
            width: double.infinity,
            decoration: BoxDecoration(
                color: kSurfaceColor,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                    color: _lastStatusColor, width: 2) // Border color changes
                ),
            child: Row(
              children: [
                Icon(
                  // Icon changes based on verdict
                  _lastStatusColor == kSuccessColor
                      ? Icons.check_circle
                      : _lastStatusColor == kDangerColor
                          ? Icons.gpp_bad
                          : Icons
                              .warning_amber, // Use warning for errors/pending
                  color: _lastStatusColor,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _lastStatusMessage.startsWith("VERDICT:")
                            ? "Last Verdict:"
                            : "Status:",
                        style: const TextStyle(color: Colors.white54, fontSize: 12),
                      ),
                      Text(
                        _lastStatusMessage.startsWith("VERDICT:")
                            ? _lastStatusMessage.substring(9)
                            : _lastStatusMessage,
                        style: TextStyle(
                            color: _lastStatusColor,
                            fontSize: 16,
                            fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
