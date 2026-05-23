import 'package:flutter/material.dart';
import 'package:app_links/app_links.dart';
import 'package:local_auth/local_auth.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart'; // REQUIRED FOR REAL GOOGLE SIGN IN
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:sentinel_prime/api/api_client.dart';
import 'package:sentinel_prime/screens/home_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sentinel_prime/screens/onboarding_screen.dart'; // Ensure this matches your filename

class LoginScreen extends StatefulWidget {
  const LoginScreen({Key? key}) : super(key: key);

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  // --- 1. THE VARIABLES ---
  final LocalAuthentication _localAuth = LocalAuthentication();
  final FirebaseAuth _firebaseAuth = FirebaseAuth.instance;
  final ApiClient _apiClient = ApiClient();

  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  bool _isLoading = false;
  bool _obscurePassword = true;

  // --- 2. THE STARTUP LOGIC ---
  @override
  void initState() {
    super.initState();

    // STEP 1: Check if they just clicked a Magic Link in their Gmail
    _checkMagicLinkSignIn();

    // STEP 2: Wait for the screen to load, then trigger the auto-unlock
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkExistingSession();
    });
  }

  // --- 3. SESSION PERSISTENCE (THE FIX) ---
  // --- 3. SESSION PERSISTENCE (THE FIX) ---
  Future<void> _checkExistingSession() async {
    // Check if Firebase remembers the user
    final User? user = _firebaseAuth.currentUser;

    if (user != null) {
      // PROACTIVE SECURITY: We found a session! Now verify their Fingerprint.
      // This prevents someone from just opening your phone and entering the app.
      final bool didAuthenticate = await _localAuth.authenticate(
        localizedReason: 'Scan fingerprint to unlock PhySentry',
        options:
            const AuthenticationOptions(stickyAuth: true, biometricOnly: true),
      );

      if (didAuthenticate) {
        if (!mounted) return;
        setState(() => _isLoading = true);

        // Sync with MongoDB to refresh their subscription status
        await _apiClient.syncUserWithCloud(
          email: user.email ?? '',
          googleId: user.uid,
          displayName: user.displayName ?? 'Agent',
        );

        // Go straight to the app (Setup or Dashboard)
        await _handlePostLoginNavigation();
      } else {
        // If they cancel the fingerprint, make sure they can still see the login form
        if (mounted) setState(() => _isLoading = false);
      }
    }
  }

  // --- 4. MAGIC LINK HANDLER ---
  Future<void> _checkMagicLinkSignIn() async {
    try {
      final initialLink = await AppLinks().getInitialLink();
      if (initialLink != null) {
        final String linkString = initialLink.toString();

        if (_firebaseAuth.isSignInWithEmailLink(linkString)) {
          final email = _emailController.text.trim();
          if (email.isNotEmpty) {
            setState(() => _isLoading = true);
            final userCredential = await _firebaseAuth.signInWithEmailAndPassword(
                email: email,
                password:
                    linkString // Or however your Magic Link logic is structured
                );

            if (userCredential.user != null) {
              await _handlePostLoginNavigation();
            }
          }
        }
      }
    } catch (e) {
      print("Magic Link Login Error: $e");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // --- 5. NAVIGATION HELPER ---
  Future<void> _handlePostLoginNavigation() async {
    final prefs = await SharedPreferences.getInstance();
    bool isFirstTime = prefs.getBool('first_time') ?? true;

    if (!mounted) return;

    if (isFirstTime) {
      Navigator.pushReplacement(
          context, MaterialPageRoute(builder: (_) => const OnboardingScreen()));
    } else {
      // It will now land here and the Dashboard will show "Premium Active"
      Navigator.pushReplacement(
          context, MaterialPageRoute(builder: (_) => const HomeScreen()));
    }
  }

  // --- 6. MAGIC LINK SENDER ---
  Future<void> _sendMagicLink() async {
    final email = _emailController.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      _showError("Please enter your email address to receive a secure link.");
      return;
    }

    setState(() => _isLoading = true);

    var actionCodeSettings = ActionCodeSettings(
      url: 'https://physentry.page.link/finishSignUp',
      handleCodeInApp: true,
      androidPackageName: 'com.sentinelprime.app',
      androidInstallApp: true,
    );

    try {
      await _firebaseAuth.sendSignInLinkToEmail(
          email: email, actionCodeSettings: actionCodeSettings);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("🛡️ MAGIC LINK SENT: Check your Gmail."),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      _showError("Magic Link failed.");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // --- EMAIL/PASSWORD SIGN IN + BIOMETRIC MFA ---
  Future<void> _processSignIn() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      _showError('Please fill in all fields.');
      return;
    }

    setState(() => _isLoading = true);

    try {
      // 1. HARDWARE MFA FIRST
      final bool didAuthenticate = await _localAuth.authenticate(
        localizedReason: 'Scan fingerprint to securely Sign In',
        options:
            const AuthenticationOptions(stickyAuth: true, biometricOnly: true),
      );

      if (!didAuthenticate) {
        _showError('Biometric verification failed.');
        setState(() => _isLoading = false);
        return;
      }

      // 2. FIREBASE VERIFICATION
      final UserCredential userCredential = await _firebaseAuth
          .signInWithEmailAndPassword(email: email, password: password);

      // 3. MONGODB SYNC
      if (userCredential.user != null) {
        await _apiClient.syncUserWithCloud(
          email: userCredential.user!.email ?? email,
          googleId: userCredential.user!.uid,
          displayName: "Agent",
        );

        if (!mounted) return;
        // UPDATED: Now calls the smart navigation helper
        await _handlePostLoginNavigation();
      }
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found') {
        _showError('No account found. Please sign up securely via Google.');
      } else if (e.code == 'wrong-password') {
        _showError('Incorrect password.');
      } else {
        _showError(e.message ?? 'Authentication error.');
      }
    } catch (e) {
      _showError('An unknown error occurred.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // --- THE REAL GOOGLE SIGN-IN LOGIC (TRUSTED LINK) ---
  Future<void> _triggerGoogleAuth() async {
    setState(() => _isLoading = true);
    try {
      // Triggers the official, native Android Google Pop-up (100% Phishing proof)
      final GoogleSignInAccount? googleUser = await GoogleSignIn().signIn();
      if (googleUser == null) {
        setState(() => _isLoading = false);
        return; // User canceled the dialog
      }

      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;
      final OAuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final UserCredential userCredential =
          await _firebaseAuth.signInWithCredential(credential);

      if (userCredential.user != null) {
        await _apiClient.syncUserWithCloud(
          email: userCredential.user!.email ?? '',
          googleId: userCredential.user!.uid,
          displayName: userCredential.user!.displayName ?? 'Agent',
        );

        if (!mounted) return;
        // UPDATED: Now calls the smart navigation helper
        await _handlePostLoginNavigation();
      }
    } catch (e) {
      _showError('Google Authentication Failed.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // --- PROFESSIONAL "TRUSTED LINK" PROMPT ---
  void _promptTrustedSignUp() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF151E32),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: Color(0xFF4C3EE8), width: 1)),
        title: const Row(
          children: [
            Icon(Icons.gpp_good, color: Colors.green),
            SizedBox(width: 10),
            Text("Trusted Link Only",
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold)),
          ],
        ),
        content: const Text(
          "To protect you from fake forms and phishing attacks, PhySentry delegates all new account creations to official, secure providers.\n\nYou will now be redirected to the real Google portal.",
          style: TextStyle(color: Colors.white70, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("CANCEL", style: TextStyle(color: Colors.grey)),
          ),
          // --- OPTION 1: MAGIC LINK (PROACTIVE) ---
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _sendMagicLink(); // Calls your new function
            },
            child: const Text("USE MAGIC LINK",
                style: TextStyle(
                    color: Colors.greenAccent, fontWeight: FontWeight.bold)),
          ),
          // --- OPTION 2: GOOGLE ---
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              _triggerGoogleAuth();
            },
            style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF4C3EE8)),
            child: const Text("USE GOOGLE",
                style: TextStyle(
                    color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  // --- ACCOUNT RECOVERY (FORGOT PASSWORD) ---
  Future<void> _resetPassword() async {
    final email = _emailController.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      _showError("Please enter a valid email address first.");
      return;
    }

    setState(() => _isLoading = true);
    try {
      await _firebaseAuth.sendPasswordResetEmail(email: email);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Secure recovery link sent to your email."),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      _showError("Failed to send recovery link. Check email.");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: Colors.redAccent));
  }

  @override
  Widget build(BuildContext context) {
    // Premium BlackNavy Theme
    const Color bgNavy = Color(0xFF0B1120);
    const Color cardColor = Color(0xFF151E32);
    const Color primaryPurple = Color(0xFF4C3EE8);

    return Scaffold(
      backgroundColor: bgNavy,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding:
                const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // --- FORCED LARGE LOGO & TIGHT TITLE ---
                SizedBox(
                  height: 250,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Hero(
                          tag: 'app_logo',
                          child: Image.asset(
                            'assets/logs.png',
                            fit: BoxFit.contain,
                          ),
                        ),
                      ),
                      Transform.translate(
                        offset: const Offset(0, -20),
                        child: RichText(
                          textAlign: TextAlign.center,
                          text: const TextSpan(
                            style: TextStyle(
                                fontSize: 34,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.5,
                                fontStyle: FontStyle.italic),
                            children: [
                              TextSpan(
                                  text: "Phy",
                                  style: TextStyle(color: Colors.redAccent)),
                              TextSpan(
                                  text: "Sentry",
                                  style: TextStyle(color: Colors.greenAccent)),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  "Real-time Phishing Protection",
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey[400], fontSize: 14),
                ),
                const SizedBox(height: 35),

                // --- UNIFORM SOCIAL BUTTONS ---
                _buildSocialButton(
                    iconSource: "assets/google_logo.png",
                    text: "Continue with Google",
                    onTap: _triggerGoogleAuth,
                    iconSize: 24.0),
                const SizedBox(height: 12),
                _buildSocialButton(
                    iconSource: FontAwesomeIcons.apple,
                    text: "Continue with Apple",
                    onTap: () => _showError("Coming soon"),
                    iconSize: 28.0),
                const SizedBox(height: 12),
                _buildSocialButton(
                    iconSource: "assets/microsoft_logo.png",
                    text: "Continue with Microsoft",
                    onTap: () => _showError("Coming soon"),
                    iconSize: 24.0),

                const SizedBox(height: 25),
                Row(
                  children: [
                    Expanded(
                        child: Divider(color: Colors.grey[800], thickness: 1)),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Text("or sign in with email",
                          style:
                              TextStyle(color: Colors.grey[500], fontSize: 13)),
                    ),
                    Expanded(
                        child: Divider(color: Colors.grey[800], thickness: 1)),
                  ],
                ),
                const SizedBox(height: 25),

                // 5. CLEAN INPUT CARD
                Container(
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.white.withOpacity(0.05)),
                  ),
                  child: Column(
                    children: [
                      TextFormField(
                        controller: _emailController,
                        style: const TextStyle(
                            color: Colors.white, fontWeight: FontWeight.w500),
                        keyboardType: TextInputType.emailAddress,
                        decoration: InputDecoration(
                          labelText: "Email Address",
                          labelStyle:
                              TextStyle(color: Colors.grey[500], fontSize: 14),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 20, vertical: 16),
                        ),
                      ),
                      Divider(height: 1, color: Colors.grey[800]),
                      TextFormField(
                        controller: _passwordController,
                        style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w500,
                            letterSpacing: 2.0),
                        obscureText: _obscurePassword,
                        decoration: InputDecoration(
                          labelText: "Password",
                          labelStyle: TextStyle(
                              color: Colors.grey[500],
                              fontSize: 14,
                              letterSpacing: 0),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 20, vertical: 16),
                          suffixIcon: IconButton(
                            icon: Icon(
                                _obscurePassword
                                    ? Icons.visibility_off
                                    : Icons.visibility,
                                color: Colors.grey[400]),
                            onPressed: () => setState(
                                () => _obscurePassword = !_obscurePassword),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // --- FORGOT PASSWORD ---
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: _resetPassword,
                    child: const Text(
                      "Forgot Password?",
                      style: TextStyle(
                          color: Color(0xFF4C3EE8),
                          fontSize: 13,
                          fontWeight: FontWeight.bold),
                    ),
                  ),
                ),

                const SizedBox(height: 10),

                // 6. MAIN SIGN IN BUTTON
                _isLoading
                    ? const Center(
                        child: CircularProgressIndicator(color: primaryPurple))
                    : ElevatedButton(
                        onPressed: _processSignIn,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primaryPurple,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 18),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(30)),
                          elevation: 5,
                          shadowColor: primaryPurple.withOpacity(0.4),
                        ),
                        child: const Text(
                          "SIGN IN TO ACCOUNT",
                          style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.5),
                        ),
                      ),

                const SizedBox(height: 20),

                // 8. TRUSTED SIGN UP PROMPT TRIGGER
                Center(
                  child: GestureDetector(
                    onTap: _promptTrustedSignUp,
                    child: const Text(
                      "Don't have an account? Create New Account",
                      style: TextStyle(
                          color: primaryPurple,
                          fontWeight: FontWeight.w600,
                          fontSize: 14),
                    ),
                  ),
                ),

                const SizedBox(height: 30),

                // 9. TERMS
                RichText(
                  textAlign: TextAlign.center,
                  text: TextSpan(
                    style: TextStyle(color: Colors.grey[600], fontSize: 12),
                    children: const [
                      TextSpan(text: "By continuing, you agree to our "),
                      TextSpan(
                          text: "Terms",
                          style: TextStyle(
                              color: primaryPurple,
                              fontWeight: FontWeight.w600)),
                      TextSpan(text: " and "),
                      TextSpan(
                          text: "Privacy Policy",
                          style: TextStyle(
                              color: primaryPurple,
                              fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSocialButton(
      {required dynamic iconSource,
      required String text,
      required VoidCallback onTap,
      double iconSize = 24.0}) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 0),
      decoration: BoxDecoration(
          color: const Color(0xFF151E32),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: Colors.white.withOpacity(0.1))),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(30),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                iconSource is String
                    ? Image.asset(iconSource, height: iconSize, width: iconSize)
                    : FaIcon(iconSource, size: iconSize, color: Colors.white),
                const SizedBox(width: 12),
                Expanded(
                    child: Text(text,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w600))),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
