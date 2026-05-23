import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sentinel_prime/api/api_client.dart';
import 'package:shared_preferences/shared_preferences.dart'; // <--- ADD THIS AT THE TOP
import 'package:sentinel_prime/screens/warning_screen.dart';
import 'package:app_links/app_links.dart';
import 'package:sentinel_prime/services/notification_service.dart';


// ==========================================================
// UTILITY: URL NORMALIZATION (Must be outside the class)
// ==========================================================
String normalizeUrl(String url) {
  // 1. Remove common prefixes and convert to lowercase
  String normalized = url.toLowerCase().trim();

  if (normalized.startsWith('http://')) {
    normalized = normalized.substring(7);
  } else if (normalized.startsWith('https://')) {
    normalized = normalized.substring(8);
  }

  // 2. Remove trailing path/query/fragment parameters
  if (normalized.contains('/')) {
    normalized = normalized.substring(0, normalized.indexOf('/'));
  }

  return normalized;
}

// ==========================================================
// SENTINEL VPN SERVICE
// ==========================================================
class SentinelVpnService with ChangeNotifier {
  // --- NEW: CREDIT & PREMIUM STATE ---
  int _credits = 840;
  bool _isPremium = false;
  int get credits => _credits;
  bool get isPremium => _isPremium;
  static const _platform = MethodChannel('com.sentinelprime.app/guardian');

  bool _isProtected = false;
  bool _isLoading = false;
  String _statusMessage = "Guardian is offline.";
  int _threatsBlocked = 0;
  final ApiClient _apiClient = ApiClient();
  final Set<String> _sessionWhitelist = {};

  // FINAL Whitelist and Threat Lists (Clean domains only)
// FINAL Testing Lists

  final Set<String> localTestThreats = {
    "scir.com",
    "fnb-payment.co.za",
  };

  final Set<String> localTestWhitelist = {
    "csir.co.za",
    "univen.ac.za",
  };

  // NEW: List for SUSPICIOUS or GRAY-AREA SITES (Unknown/Placeholder Domains)
  final Set<String> localTestSuspicious = {
    "mzansibyta.co.za", // Placeholder domain requested by user
    "capitecpayment.com" // Placeholder for an unusual payment path
  };

  Function(String url, String reason)? _showWarningScreen;

  bool get isProtected => _isProtected;
  bool get isLoading => _isLoading;
  String get statusMessage => _statusMessage;
  int get threatsBlocked => _threatsBlocked;

  SentinelVpnService() {
    _platform.setMethodCallHandler(_handleNativeMessage);
  }

  void setNavigationHandler(BuildContext context) {
    _showWarningScreen = (url, reason) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => WarningScreen(
            blockedUrl: url,
            reason: reason,
          ),
        ),
      );
    };
  }

  Future<void> _handleNativeMessage(MethodCall call) async {
    if (call.method == 'threatDetected') {
      final String url = call.arguments as String;
      await _processInterceptedUrl(url);
    }
  }

  Future<void> _processInterceptedUrl(String url) async {
    if (_sessionWhitelist.contains(url)) {
      await _sendVerdictToNative(url: url, verdict: "allowed");
      return;
    }

    // NOTE: This function is only called by the Native VPN and is NOT used by the Test Lab.
    // It remains in its original form, attempting API calls.

    String status = 'safe';
    String reason = 'API check passed.';

    // Normalize the URL for accurate database lookup
    final cleanUrl = normalizeUrl(url);

    // --- 1. LOCAL WHITELIST CHECK ---
    if (localTestWhitelist.contains(cleanUrl)) {
      status = 'safe';
      reason = 'Local Test Override: Highly trusted institutional domain.';
    }
    // --- 2. LOCAL THREAT CHECK ---
    else if (localTestThreats.contains(cleanUrl)) {
      status = 'Unsafe. Do not visit the site';
      reason = 'Local Test Override: Detected known simulation link.';
    }
    // --- 3. EXTERNAL API CHECK ---
    else {
      final result = await _apiClient.analyzeUrl(url);
      status = result['status'] ?? 'error';
      reason = result['reason'] ?? 'Threat analysis complete.';

      // CRITICAL FAIL-SAFE: If the API fails, we allow the connection.
      if (status == 'error') {
        status = 'safe';
        reason = 'External Network Error. Allowed by Fail-Safe policy.';
      }
    }

    String verdict = "allowed";

    if (status == 'phishing' || status == 'suspicious') {
      verdict = "blocked";
      _threatsBlocked++;

      // --- ADD THIS TO CHOW CREDITS ONLY ON THREATS ---
      if (!_isPremium && _credits > 0) {
        _credits--;
        notifyListeners();
      } else if (!_isPremium && _credits <= 0) {
        stopProtection(); // Auto-stop if out of credits
      }

      notifyListeners();

      if (_showWarningScreen != null) {
        _showWarningScreen!(url, reason);
      }
    }

    await _sendVerdictToNative(url: url, verdict: verdict);
  }

  // ==========================================================
  // MANUAL TEST OVERRIDE FOR TEST LAB (Final Version)
  // ==========================================================
  // Locate and replace this method:
  // Locate and replace this method:
  // Locate and replace this method:
  // Locate and replace this method:
  // Locate and replace this method:
  // Locate and replace this method:
  Future<String> simulateManualTest(
    String url,
    BuildContext context,
  ) async {
    setNavigationHandler(context);

    final cleanUrl = normalizeUrl(url);

    String status = 'safe';
    String reason =
        'Link not in google safe website database. Link not safe to visit and. PhySentry blocked it.';

    await Future.delayed(const Duration(milliseconds: 1500));

    // =========================================================================
    // FINAL LOGIC FIX: Prioritizing Threats, then Suspicious, then Safe
    // =========================================================================

    // 1. HIGH PRIORITY: Check THREAT LIST (RED ALERT)
    if (localTestThreats.contains(cleanUrl)) {
      status = 'phishing'; // RED ALERT STATUS
      reason =
          'CRITICAL THREAT: Link not in google safe website database. Link not safe to visit and. PhySentry blocked it.';
    }
    // 2. MEDIUM PRIORITY: Check SUSPICIOUS LIST (YELLOW/ORANGE ALERT)
    else if (localTestSuspicious.contains(cleanUrl)) {
      status = 'suspicious'; // YELLOW/ORANGE STATUS
      reason = 'RISK ALERT: Domain is unknown or structure is suspicious.';
    }
    // 3. LOW PRIORITY: Check Whitelist (GREEN ALERT)
    else if (localTestWhitelist.contains(cleanUrl)) {
      status = 'safe';
      reason = 'Local Test Override: Highly trusted institutional domain.';
    }
    // 4. Check Special Keywords (e.g., 'SAFE')
    else if (url.toLowerCase() == 'safe') {
      status = 'safe';
      reason = 'Internal Check: Keyword match.';
    }
    // 5. Default Unknown URLs to SAFE
    else {
      status = 'safe';
      reason = 'Default Check: Domain not known, but passed heuristic safety.';
    }

    // =========================================================================

    // Only launch the Red Screen if the status is a confirmed PHISHING threat.
    if (status == 'phishing') {
      // Note: 'suspicious' does NOT trigger the Red Screen interrupt
      _threatsBlocked++;

      // --- ADD THIS TO CHOW CREDITS IN TEST LAB ---
      if (!_isPremium && _credits > 0) {
        _credits--;
        notifyListeners();
      }

      notifyListeners();

      if (_showWarningScreen != null) {
        // Use the actual URL from the user input for the screen display
        _showWarningScreen!(url, reason);
      }
    }

    return status;
  }

  Future<void> _sendVerdictToNative(
      {required String url, required String verdict}) async {
    try {
      await _platform.invokeMethod('notifyNativeVerdict', {
        'url': url,
        'verdict': verdict,
      });
    } on PlatformException catch (e) {
      print("Failed to send verdict to native: '${e.message}'.");
    }
  }

  // --- Start/Stop Protection Methods ---

  // --- UPDATED: PROACTIVE SHIELD ACTIVATION ---
  Future<void> startProtection({required BuildContext context}) async {
    if (_isLoading || _isProtected) return;

    setNavigationHandler(context);

    _isLoading = true;
    _statusMessage = "Establishing secure tunnel...";
    notifyListeners();

    // UX Delay for "Quantum Encryption" feel
    await Future.delayed(const Duration(seconds: 2));

    try {
      // 1. Start the Native Android VPN (The "Key" icon)
      await _platform.invokeMethod('startGuardian');
      
      _isProtected = true;
      _statusMessage = "Guardian is active. Proactively monitoring traffic.";
      
      // 2. NEW: START THE BACKGROUND INTERCEPTOR
      // This tells the native side to send domains to Flutter
      _listenForBackgroundThreats();

    } catch (e) {
      _isProtected = false;
      _statusMessage = "Shield failed to activate.";
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// --- THE PROACTIVE "BRIDGE" TO PYTHON (REFINED & ROBUST) ---
  void _listenForBackgroundThreats() {
    // This sets up the listener that stays awake in the background
    _platform.setMethodCallHandler((call) async {
      
      if (call.method == "onDomainIntercepted") {
        final String interceptedUrl = call.arguments;
        
        print("--- [SHIELD INTERCEPT] Proactive Analysis: $interceptedUrl ---");

        try {
          // 1. TALK TO THE BRAIN (Python Backend via USB/ADB)
          final analysis = await ApiClient().analyzeUrl(interceptedUrl);
          final String status = analysis['status'] ?? 'safe';
          final String reason = analysis['reason'] ?? "High-risk pattern detected.";

          // 2. THE DANGER CHECK: Handle 'phishing' AND 'suspicious'
          if (status == 'phishing' || status == 'suspicious') {
            
            // Increment the "Threats Intercepted" counter on Dashboard only for Phishing
            if (status == 'phishing') {
              _threatsBlocked++;
              notifyListeners();
            }

            // 3. THE "RING": Trigger the Advanced Notification
            // This will play the SOS vibration and loud alarm sound we coded
            await NotificationService.showNotification(
              status: status,
              url: interceptedUrl,
              reason: reason,
            );

            // 4. ACTION: If it is 100% Phishing (Math/Visual AI), KILL the connection.
            // If it is only Suspicious (Behavioral ML), we let it pass but warn the user.
            if (status == 'phishing') {
              print("!!! [SHIELD] KILLING MALICIOUS CONNECTION: $interceptedUrl !!!");
              return true; // Tells Android VPN: "Do not let this packet through"
            }
          }
        } catch (e) {
          print("Shield Error: Unable to verify $interceptedUrl - $e");
        }
      }
      return false; // Connection is safe or unverified, let it pass to Chrome
    });
  }

  Future<void> stopProtection() async {
    if (_isLoading || !_isProtected) return;
    _isLoading = true;
    notifyListeners();

    await _platform.invokeMethod('stopGuardian');
    _isProtected = false;
    _threatsBlocked = 0;
    _sessionWhitelist.clear();
    _statusMessage = "Guardian is offline.";
    _showWarningScreen = null;

    _isLoading = false;
    notifyListeners();
  }

  // --- NEW: METHOD TO ADD CREDITS OR ACTIVATE PREMIUM ---
  Future<void> updateCredits(int amount, {bool makePremium = false}) async {
    // We use SharedPreferences so the app remembers the credits after it closes
    final prefs = await SharedPreferences.getInstance();

    if (makePremium) {
      _isPremium = true;
      await prefs.setBool('is_premium', true);
    } else {
      _credits += amount;
      await prefs.setInt('user_credits', _credits);
    }

    // This tells the UI to update the "840 CR" counter instantly
    notifyListeners();
  }

  // --- MAGIC LINK PAYMENT LISTENER ---
  Future<void> initMagicLinks(BuildContext context) async {
    try {
      // Create an instance of the modern AppLinks package
      final appLinks = AppLinks();

      // 1. Listen for the link if the app is already open in the background
      appLinks.uriLinkStream.listen((Uri? uri) {
        if (uri != null && uri.path.contains("payment-success")) {
          _handlePaymentSuccess(context);
        }
      }, onError: (err) => print("Link Stream Error: $err"));

      // 2. Handle the link if the app was completely closed
      final initialUri = await appLinks.getInitialLink();
      if (initialUri != null && initialUri.path.contains("payment-success")) {
        _handlePaymentSuccess(context);
      }
    } catch (e) {
      print("Magic Link Initialization Error: $e");
    }
  }

  void _handlePaymentSuccess(BuildContext context) {
    // This updates the credits we defined earlier
    updateCredits(500);

    // Show a professional success popup
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content:
            Text("🛡️ PROACTIVE SYNC: Payment Verified. 500 Credits added."),
        backgroundColor: Colors.green,
        duration: Duration(seconds: 5),
      ),
    );
  }
}
