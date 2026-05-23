package com.example.sentinel_prime_final

import android.app.Notification
import android.app.PendingIntent
import android.content.Intent
import android.net.VpnService
import android.os.Build
import android.os.ParcelFileDescriptor
import androidx.core.app.NotificationCompat
import io.flutter.Log
import java.util.concurrent.LinkedBlockingQueue
import java.util.concurrent.ThreadPoolExecutor
import java.util.concurrent.TimeUnit
import kotlin.concurrent.thread

object PacketParser {
    fun getDnsQueryDomain(packet: ByteArray): String? {
        try {
            if (packet.size < 42 || packet[9].toInt() != 17) return null 
            if (((packet[22].toInt() and 0xFF) shl 8) or (packet[23].toInt() and 0xFF) != 53) return null

            var offset = 42
            val domainParts = mutableListOf<String>()
            while (offset < packet.size && packet[offset].toInt() != 0) {
                val length = packet[offset].toInt()
                if (offset + length + 1 > packet.size) return null 
                domainParts.add(String(packet, offset + 1, length))
                offset += length + 1
            }
            return if (domainParts.isNotEmpty()) domainParts.joinToString(".") else null
        } catch (e: Exception) { return null }
    }
}

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == "ACTION_STOP_VPN") {
            stopVpn()
            return START_NOT_STICKY
        }

        val pendingIntent: PendingIntent = Intent(this, MainActivity::class.java).let { notificationIntent ->
            val pendingFlags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0
            PendingIntent.getActivity(this, 0, notificationIntent, pendingFlags)
        }

        val notification: Notification = NotificationCompat.Builder(this, MainActivity.NOTIFICATION_CHANNEL_ID)
            .setContentTitle("PhySentry Active")
            .setContentText("Quantum Intel Core is monitoring traffic.")
            .setSmallIcon(android.R.drawable.ic_dialog_info)
            .setContentIntent(pendingIntent)
            .build()
        startForeground(1, notification)


    // --- PACKET REBUILDER (Do not touch) ---
    private fun buildDnsResponse(requestPacket: ByteArray, responsePayload: ByteArray): ByteArray {
        val ipHeaderLen = (requestPacket[0].toInt() and 0x0F) * 4
        val totalLen = ipHeaderLen + 8 + responsePayload.size
        val response = ByteArray(totalLen)

        System.arraycopy(requestPacket, 0, response, 0, ipHeaderLen)
        response[2] = (totalLen shr 8).toByte()
        response[3] = (totalLen and 0xFF).toByte()

        for (i in 0..3) {
            val temp = response[12 + i]
            response[12 + i] = response[16 + i]
            response[16 + i] = temp
        }

        response[10] = 0
        response[11] = 0
        var sum = 0
        var i = 0
        var len = ipHeaderLen
        while (len > 1) {
            sum += ((response[i].toInt() and 0xFF) shl 8) or (response[i + 1].toInt() and 0xFF)
            i += 2; len -= 2
        }
        if (len > 0) sum += (response[i].toInt() and 0xFF) shl 8
        while ((sum shr 16) > 0) sum = (sum and 0xFFFF) + (sum shr 16)
        val ipChecksum = sum.inv() and 0xFFFF
        response[10] = (ipChecksum shr 8).toByte()
        response[11] = (ipChecksum and 0xFF).toByte()

        val udpOffset = ipHeaderLen
        response[udpOffset] = requestPacket[ipHeaderLen + 2]
        response[udpOffset + 1] = requestPacket[ipHeaderLen + 3]
        response[udpOffset + 2] = requestPacket[ipHeaderLen]
        response[udpOffset + 3] = requestPacket[ipHeaderLen + 1]

        val udpLen = 8 + responsePayload.size
        response[udpOffset + 4] = (udpLen shr 8).toByte()
        response[udpOffset + 5] = (udpLen and 0xFF).toByte()
        response[udpOffset + 6] = 0
        response[udpOffset + 7] = 0

        System.arraycopy(responsePayload, 0, response, udpOffset + 8, responsePayload.size)
        return response
    }

    override fun onDestroy() {
        stopVpn()
        super.onDestroy()
    }
}