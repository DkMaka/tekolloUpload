import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/material.dart';
import 'dart:typed_data';

typedef SelectNotificationCallback = Future<void> Function(String? payload);

class NotificationService {
  static final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  // --- STEP 1: PRE-CREATE THE LOUD CHANNELS ---
  static Future<void> initialize(
      {required SelectNotificationCallback onSelectNotification}) async {
    const InitializationSettings initializationSettings =
        InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(),
    );

    await _notificationsPlugin.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) async {
        onSelectNotification(response.payload);
      },
    );

    // CRITICAL: We create the channel here with the 'alert_siren' sound.
    // If you don't do this, Android uses the default system sound.
    const AndroidNotificationChannel criticalChannel = AndroidNotificationChannel(
      'physentry_critical_v4', // New ID to force reset
      'Critical Security Alerts',
      description: 'Loud alarm for background phishing blocks',
      importance: Importance.max,
      playSound: true,
      sound: RawResourceAndroidNotificationSound('alert_siren'), // YOUR FILE
      enableVibration: true,
      ledColor: Colors.red,
    );

    await _notificationsPlugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(criticalChannel);
  }

  static Future<void> showNotification({
    required String status,
    required String url,
    required String reason,
  }) async {
    bool isVisualAi = reason.contains("VISUAL AI");
    bool isPhishing = status == 'phishing' || isVisualAi;
    bool isSuspicious = status == 'suspicious';

    final List<AndroidNotificationAction> actions = isSuspicious
        ? [
            const AndroidNotificationAction(
              'proceed_action',
              'Proceed Anyway',
              showsUserInterface: true,
            ),
          ]
        : [];

    // Use V4 to ensure the sound/vibration logic is fresh
    String channelId = 'physentry_critical_v4';
    String channelName = 'Critical Security Alerts';
    Color color = const Color(0xFFe74c3c);
    String title = 'SENTINEL: DANGER BLOCKED';

    if (isVisualAi) {
      channelId = 'physentry_visual_ai_v4';
      channelName = 'Visual Intelligence Alerts';
      color = Colors.redAccent;
      title = '🚨 VISUAL AI: FAKE BRAND DETECTED';
    } else if (isSuspicious) {
      channelId = 'physentry_warnings_v4';
      channelName = 'Behavioral Warnings';
      color = const Color(0xFFf39c12);
      title = 'SENTINEL: HEADS UP';
    }

    final String body = isVisualAi
        ? '<b>CRITICAL:</b> PhySentry <i>saw</i> a brand logo on an unauthorized site.<br><br><b>Site:</b> $url'
        : '<b>Forensic Finding:</b> $reason<br><br><b>Site:</b> <i>$url</i>';

    // --- LONG VIBRATION PATTERN (Ring feel) ---
    // [Wait 0ms, Buzz 1000ms, Wait 500ms, Buzz 1000ms, Wait 500ms, Buzz 1000ms]
    final Int64List vibrationPattern = Int64List.fromList([0, 1000, 500, 1000, 500, 1000]);

    NotificationDetails notificationDetails = NotificationDetails(
      android: AndroidNotificationDetails(
        channelId,
        channelName,
        actions: actions,
        importance: Importance.max,
        priority: Priority.max,
        color: color,
        ongoing: isPhishing,
        
        // --- THE "FORCE RING" LOGIC ---
        fullScreenIntent: true,
        category: AndroidNotificationCategory.alarm,
        enableVibration: true,
        vibrationPattern: vibrationPattern, // Custom buzz
        playSound: true,
        // MUST match the file name in android/app/src/main/res/raw/
        sound: const RawResourceAndroidNotificationSound('alert_siren'), 
        // ------------------------------

        styleInformation: BigTextStyleInformation(
          body,
          htmlFormatBigText: true,
          contentTitle: '<b>$title</b>',
          htmlFormatContentTitle: true,
        ),
      ),
      iOS: const DarwinNotificationDetails(presentSound: true),
    );

    await _notificationsPlugin.show(
      DateTime.now().millisecondsSinceEpoch.toSigned(31),
      title,
      body,
      notificationDetails,
      payload: isSuspicious ? url : null,
    );
  }
}