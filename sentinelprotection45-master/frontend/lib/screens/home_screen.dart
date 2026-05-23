import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:sentinel_prime/api/api_client.dart';
import 'package:sentinel_prime/services/sentinel_vpn_service.dart';
import 'package:sentinel_prime/screens/settings_screen.dart';
import 'package:sentinel_prime/screens/test_lab_screen.dart';

// --- PREMIUM BRAND COLORS ---
const Color kPrimaryBrandColor = Color(0xFF4C3EE8); // Upgraded Purple
const Color kBackgroundColor = Color(0xFF0B1120); // Deep Navy
const Color kSurfaceColor = Color(0xFF151E32); // Lighter Navy Card
const Color kSuccessColor = Color(0xFF00E676);
const Color kDangerColor = Color(0xFFFF5252);
const Color kTextColor = Colors.white;

class HomeScreen extends StatefulWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;

  // Added the 3rd Screen: Intel Feed
  final List<Widget> _screens = [
    const GuardianStatusScreen(),
    const IntelFeedScreen(), // NEW TAB
    const TestLabScreen(),
  ];

  Future<void> _handleShieldTap(
      BuildContext context, SentinelVpnService vpnService) async {
    if (vpnService.isProtected) {
      await vpnService.stopProtection();
    } else {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (BuildContext dialogContext) {
          return AlertDialog(
            backgroundColor: kSurfaceColor,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: const BorderSide(color: kPrimaryBrandColor, width: 1)),
            title: const Text("Activate Proactive Shield?",
                style:
                    TextStyle(color: kTextColor, fontWeight: FontWeight.bold)),
            content: const Text(
                "PhySentry will establish a secure Quantum Tunnel to intercept phishing attempts before they reach your browser.",
                style: TextStyle(color: Colors.white70)),
            actions: <Widget>[
              TextButton(
                  child: const Text("CANCEL",
                      style: TextStyle(color: Colors.grey)),
                  onPressed: () => Navigator.of(dialogContext).pop()),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                    backgroundColor: kPrimaryBrandColor),
                child:
                    const Text("ACTIVATE", style: TextStyle(color: kTextColor)),
                onPressed: () {
                  Navigator.of(dialogContext).pop();
                  vpnService.startProtection(context: context);
                },
              ),
            ],
          );
        },
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<SentinelVpnService>(
      builder: (context, vpnService, child) {
        return Scaffold(
          backgroundColor: kBackgroundColor,
          // --- TOP BAR WITH CREDITS ---
          appBar: AppBar(
            backgroundColor: kBackgroundColor,
            elevation: 0,
            title: RichText(
              text: const TextSpan(
                style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    fontStyle: FontStyle.italic),
                children: [
                  TextSpan(text: "Phy", style: TextStyle(color: kDangerColor)),
                  TextSpan(
                      text: "Sentry", style: TextStyle(color: kSuccessColor)),
                ],
              ),
            ),
            actions: [
              // QUANTUM CREDIT COUNTER
              Center(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: kPrimaryBrandColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(15),
                    border:
                        Border.all(color: kPrimaryBrandColor.withOpacity(0.3)),
                  ),
                  child: Row(
                    children: const [
                      Icon(Icons.bolt, color: Colors.amber, size: 14),
                      SizedBox(width: 4),
                      Text("840 CR",
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
              ),
              IconButton(
                icon:
                    const Icon(Icons.settings_outlined, color: Colors.white70),
                onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (context) => const SettingsScreen())),
              ),
            ],
          ),
          body: IndexedStack(
            index: _selectedIndex,
            children: _screens,
          ),
          bottomNavigationBar: BottomNavigationBar(
            currentIndex: _selectedIndex,
            onTap: (index) => setState(() => _selectedIndex = index),
            backgroundColor: kSurfaceColor,
            selectedItemColor: kPrimaryBrandColor,
            unselectedItemColor: kTextColor.withOpacity(0.4),
            type: BottomNavigationBarType.fixed,
            items: const [
              BottomNavigationBarItem(
                  icon: Icon(Icons.shield_rounded), label: 'Guardian'),
              BottomNavigationBarItem(
                  icon: Icon(Icons.public_rounded), label: 'Intel Feed'),
              BottomNavigationBarItem(
                  icon: Icon(Icons.science_rounded), label: 'Test Lab'),
            ],
          ),
        );
      },
    );
  }
}

class GuardianStatusScreen extends StatelessWidget {
  const GuardianStatusScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final vpnService = Provider.of<SentinelVpnService>(context);
    final _HomeScreenState? homeScreenState =
        context.findAncestorStateOfType<_HomeScreenState>();

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      child: Column(
        children: [
          // STATUS INDICATOR
          Text(
            vpnService.isLoading
                ? "UPDATING ENGINE..."
                : (vpnService.isProtected
                    ? "PROACTIVE SHIELD ACTIVE"
                    : "SYSTEM UNPROTECTED"),
            style: TextStyle(
              color: vpnService.isProtected ? kSuccessColor : kDangerColor,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 30),

          // THE MAIN SHIELD ORB
          GestureDetector(
            onTap: vpnService.isLoading
                ? null
                : () => homeScreenState?._handleShieldTap(context, vpnService),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 500),
              height: 220,
              width: 220,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: vpnService.isProtected
                    ? kSuccessColor.withOpacity(0.05)
                    : kDangerColor.withOpacity(0.05),
                boxShadow: [
                  BoxShadow(
                      color: vpnService.isProtected
                          ? kSuccessColor.withOpacity(0.2)
                          : kDangerColor.withOpacity(0.1),
                      blurRadius: 40,
                      spreadRadius: 10)
                ],
                border: Border.all(
                    color: vpnService.isProtected
                        ? kSuccessColor
                        : kDangerColor.withOpacity(0.3),
                    width: 3),
              ),
              child: Center(
                child: vpnService.isLoading
                    ? const CircularProgressIndicator(color: kTextColor)
                    : Icon(
                        vpnService.isProtected
                            ? Icons.shield
                            : Icons.gpp_bad_rounded,
                        size: 90,
                        color: vpnService.isProtected
                            ? kSuccessColor
                            : kDangerColor),
              ),
            ),
          ),
          const SizedBox(height: 40),

          // SESSION STATISTICS CARD
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
                color: kSurfaceColor,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white.withOpacity(0.05))),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("THREATS INTERCEPTED",
                        style: TextStyle(
                            color: kTextColor.withOpacity(0.5),
                            fontSize: 12,
                            fontWeight: FontWeight.bold)),
                    const SizedBox(height: 5),
                    Text("${vpnService.threatsBlocked}",
                        style: const TextStyle(
                            color: kPrimaryBrandColor,
                            fontSize: 28,
                            fontWeight: FontWeight.bold)),
                  ],
                ),
                const Icon(Icons.radar_rounded,
                    color: kPrimaryBrandColor, size: 40),
              ],
            ),
          ),
          const SizedBox(height: 30),

        
          const SizedBox(height: 15),
          _buildActivityCard("Blocked Malicious URL", "bank-login-verify.net",
              "2m ago", kDangerColor),
          _buildActivityCard("System Scan Complete", "No vulnerabilities found",
              "1h ago", kSuccessColor),
          _buildActivityCard("Phishing Email Quarantined",
              "Urgent: Account Suspended", "3h ago", Colors.orangeAccent),
        ],
      ),
    );
  }

  Widget _buildActivityCard(
      String title, String subtitle, String time, Color color) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
          color: kSurfaceColor, borderRadius: BorderRadius.circular(15)),
      child: Row(
        children: [
          Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                  color: color.withOpacity(0.1), shape: BoxShape.circle),
              child: Icon(Icons.security, color: color, size: 18)),
          const SizedBox(width: 15),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(title,
                    style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 13)),
                Text(subtitle,
                    style: TextStyle(color: Colors.white38, fontSize: 11)),
              ])),
          Text(time, style: TextStyle(color: Colors.white24, fontSize: 10)),
        ],
      ),
    );
  }
}

// --- UPDATED: REAL-TIME OSINT INTEL FEED WITH GLOBAL REPORTING ---
// --- UPDATED: PROFESSIONAL INTEL FEED WITH LIVE DISCUSSIONS & PULSE ---
class IntelFeedScreen extends StatefulWidget {
  const IntelFeedScreen({Key? key}) : super(key: key);

  @override
  State<IntelFeedScreen> createState() => _IntelFeedScreenState();
}

class _IntelFeedScreenState extends State<IntelFeedScreen> {
  // --- 1. ANALYZE PULSE: DEEP FORENSIC SCAN ---
  void _analyzePulse(String url) {
    if (url.isEmpty) return;

    showModalBottomSheet(
      context: context,
      backgroundColor: kSurfaceColor,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(25))),
      isScrollControlled: true,
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        height: MediaQuery.of(context).size.height * 0.6,
        child: Column(
          children: [
            const Text("QUANTUM PULSE ANALYSIS",
                style: TextStyle(
                    color: kPrimaryBrandColor,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2)),
            const SizedBox(height: 10),
            Text(url,
                style: const TextStyle(color: Colors.white24, fontSize: 10),
                maxLines: 1,
                overflow: TextOverflow.ellipsis),
            const Divider(color: Colors.white10, height: 30),
            Expanded(
              child: FutureBuilder<Map<String, dynamic>>(
                future:
                    ApiClient().analyzeUrl(url), // Your REAL Forensic Engine
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(
                        child: CircularProgressIndicator(
                            color: kPrimaryBrandColor));
                  }
                  final result = snapshot.data ??
                      {'status': 'error', 'reason': 'Forensic link failed'};
                  bool isPhish = result['status'] == 'phishing' ||
                      result['status'] == 'suspicious';

                  return Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                          isPhish
                              ? Icons.gpp_bad_rounded
                              : Icons.verified_user_rounded,
                          color: isPhish ? kDangerColor : kSuccessColor,
                          size: 80),
                      const SizedBox(height: 20),
                      Text(
                          "STATUS: ${result['status'].toString().toUpperCase()}",
                          style: TextStyle(
                              color: isPhish ? kDangerColor : kSuccessColor,
                              fontSize: 20,
                              fontWeight: FontWeight.bold)),
                      const SizedBox(height: 15),
                      Text(result['reason'] ?? "Clean",
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              color: Colors.white70, fontSize: 14)),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- 2. VIEW DISCUSSIONS: COMMUNITY CHAT ---
  void _openDiscussions(String threatId, String title) {
    final TextEditingController _commentCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      backgroundColor: kSurfaceColor,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(25))),
      builder: (context) => Padding(
        padding:
            EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: Container(
          padding: const EdgeInsets.all(20),
          height: 500,
          child: Column(
            children: [
              Text("Discussion: $title",
                  style: const TextStyle(
                      color: Colors.white, fontWeight: FontWeight.bold)),
              const SizedBox(height: 20),
              Expanded(
                child: FutureBuilder<List<dynamic>>(
                  future: ApiClient()
                      .fetchComments(threatId), // Fetching from MongoDB
                  builder: (context, snapshot) {
                    final comments = snapshot.data ?? [];
                    if (comments.isEmpty)
                      return const Center(
                          child: Text("No discussions yet. Be the first!",
                              style: TextStyle(color: Colors.white24)));
                    return ListView.builder(
                      itemCount: comments.length,
                      itemBuilder: (context, index) => ListTile(
                        leading: const CircleAvatar(
                            backgroundColor: kPrimaryBrandColor,
                            child: Icon(Icons.person,
                                size: 14, color: Colors.white)),
                        title: Text(comments[index]['user'] ?? "Agent",
                            style: const TextStyle(
                                color: kPrimaryBrandColor,
                                fontSize: 12,
                                fontWeight: FontWeight.bold)),
                        subtitle: Text(comments[index]['text'] ?? "",
                            style: const TextStyle(color: Colors.white70)),
                      ),
                    );
                  },
                ),
              ),
              const Divider(color: Colors.white10),
              TextField(
                controller: _commentCtrl,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: "Add to the discussion...",
                  hintStyle: const TextStyle(color: Colors.white24),
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.send, color: kPrimaryBrandColor),
                    onPressed: () async {
                      if (_commentCtrl.text.isNotEmpty) {
                        await ApiClient().postComment(
                            threatId, "me@gmail.com", _commentCtrl.text);
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                                content: Text("Comment posted proactively.")));
                      }
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showReportDialog(BuildContext context) {
    final TextEditingController _urlCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: kSurfaceColor,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: kPrimaryBrandColor, width: 1)),
        title: const Text("Global OSINT Report",
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        content: TextField(
          controller: _urlCtrl,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
              hintText: "Paste suspicious URL here",
              hintStyle: TextStyle(color: Colors.white24)),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("CANCEL")),
          ElevatedButton(
            onPressed: () async {
              await ApiClient().reportPhishingLink(
                  _urlCtrl.text, "user@example.com", "Manual Report");
              Navigator.pop(context);
              setState(() {}); // Refresh the feed
            },
            child: const Text("SUBMIT"),
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: kPrimaryBrandColor,
        onPressed: () => _showReportDialog(context),
        icon:
            const Icon(Icons.report_gmailerrorred_rounded, color: Colors.white),
        label: const Text("REPORT THREAT",
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          setState(() {}); // This re-triggers the FutureBuilder
        },
        child: FutureBuilder<List<dynamic>>(
          future: ApiClient().fetchGlobalThreatIntel(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting)
              return const Center(
                  child: CircularProgressIndicator(color: kPrimaryBrandColor));
            final threats = snapshot.data ?? [];
            if (threats.isEmpty)
              return const Center(
                  child: Text("Feed Offline",
                      style: TextStyle(color: Colors.white24)));

            return ListView.builder(
              padding: const EdgeInsets.all(24),
              itemCount: threats.length,
              itemBuilder: (context, index) {
                final pulse = threats[index];
                
                return ListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                  tileColor: kSurfaceColor,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15)),
                  leading: const Icon(Icons.radar_rounded,
                      color: kPrimaryBrandColor, size: 30),
                  title: Text(pulse['title'] ?? "Unknown Threat",
                      style: const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.bold)),
                  subtitle: Text(pulse['url'] ?? "",
                      style: const TextStyle(color: Colors.white70)),
                  onTap: () => _analyzePulse(pulse['url'] ?? ""),
                  onLongPress: () =>
                      _openDiscussions(pulse['_id'].toString(), pulse['title']),
                