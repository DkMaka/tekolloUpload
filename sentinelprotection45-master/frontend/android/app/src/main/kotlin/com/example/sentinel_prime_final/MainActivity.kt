package com.example.sentinel_prime_final

import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.Context
import android.content.Intent
import android.net.VpnService
import android.os.Build
import android.os.Handler
import android.os.Looper

import io.flutter.embedding.android.FlutterFragmentActivity 
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity: FlutterFragmentActivity() {
    // UPDATED: Matches the channel name in your sentinel_vpn_service.dart
    private val CHANNEL = "com.sentinelprime.app/guardian"

    companion object {
        const val NOTIFICATION_CHANNEL_ID = "SentinelGuardianChannel"
        var methodChannel: MethodChannel? = null
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        createNotificationChannel()

        val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
        methodChannel = channel
        
        // --- BRIDGE FROM FLUTTER TO KOTLIN ---
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "startGuardian" -> {
                    startVpnService()
                    result.success(null)
                }
                "stopGuardian" -> {
                    stopVpnService()
                    result.success(null)
                }
                "notifyNativeVerdict" -> {
                    val url = call.argument<String>("url")
                    val verdict = call.argument<String>("verdict")
                    if (url != null && verdict != null) {
                        SentinelVpnService.receiveVerdict(url, verdict)
                    }
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }

        // --- BRIDGE FROM KOTLIN (VPN) TO FLUTTER (RING LOGIC) ---
        // This is what catches links from WhatsApp/SMS in the background
        SentinelVpnService.eventSink = { url ->
            runOnUiThread {
                // This triggers the 'onDomainIntercepted' function in your Dart code
                channel.invokeMethod("onDomainIntercepted", url, object : MethodChannel.Result {
                    override fun success(result: Any?) {
                        // If Flutter returns 'true', we tell the VPN to kill the connection
                        val shouldBlock = result as? Boolean ?: false
                        if (shouldBlock) {
                            SentinelVpnService.receiveVerdict(url, "phishing")
                        }
                    }
                    override fun error(code: String, msg: String?, details: Any?) {}
                    override fun notImplemented() {}
                })
            }
        }
    }

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val name = "Sentinel Guardian Service"
            val descriptionText = "Persistent protection for PhySentry."
            val importance = NotificationManager.IMPORTANCE_LOW 
            val channel = NotificationChannel(NOTIFICATION_CHANNEL_ID, name, importance).apply {
                description = descriptionText
            }
            val notificationManager: NotificationManager =
                getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            notificationManager.createNotificationChannel(channel)
        }
    }
    
    private fun startVpnService() {
        val intent = VpnService.prepare(this)
        if (intent != null) {
            startActivityForResult(intent, 1)
        } else {
            onActivityResult(1, RESULT_OK, null)
        }
    }
    
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == 1 && resultCode == RESULT_OK) {
            val intent = Intent(this, SentinelVpnService::class.java)
            startService(intent)
        }
    }
    
    private fun stopVpnService() {
        val intent = Intent(this, SentinelVpnService::class.java)
        intent.action = "ACTION_STOP_VPN" 
        startService(intent) 
    }
}