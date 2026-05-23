import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart'; // ADD THIS IMPORT
import 'package:sentinel_prime/screens/login_screen.dart';
import 'package:sentinel_prime/services/notification_service.dart';
import 'package:sentinel_prime/services/sentinel_vpn_service.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';


void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();

  // Initialize the notification service
  await NotificationService.initialize(
    onSelectNotification: (String? payload) async {
      if (payload != null && payload.startsWith('http')) {
        print('[main.dart] User interacted with threat: $payload');
      }
    },
  );

  // Request Notification Permissions (Android 13+)
  final flutterNotifications = FlutterLocalNotificationsPlugin();
  await flutterNotifications
      .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
      ?.requestNotificationsPermission();

  runApp(const SentinelPrimeApp());
}

class SentinelPrimeApp extends StatelessWidget {
  const SentinelPrimeApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => SentinelVpnService(),
      child: MaterialApp(
        title: 'PhySentry',
        theme: ThemeData.dark().copyWith(
          primaryColor: const Color(0xFF4C3EE8),
          scaffoldBackgroundColor: const Color(0xFF0B1120),
          colorScheme: const ColorScheme.dark().copyWith(
            secondary: const Color(0xFF4C3EE8),
          ),
        ),
        debugShowCheckedModeBanner: false,
        home: const AuthWrapper(), 
      ),
    );
  }
}

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        // 1. While checking firebase state, show a spinner
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            backgroundColor: Color(0xFF0B1120),
            body: Center(child: CircularProgressIndicator(color: Color(0xFF4C3EE8))),
          );
        }

        if (snapshot.hasData) {
          return const LoginScreen();
        }
        return const LoginScreen();
      },
    );
  }
}