import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;

class ApiClient {
  // Make sure this IP matches your Docker host machine exactly
  // Use the Ethernet 3 (USB Tethering) IP
    final String _baseUrl = "http://localhost:8080";

    Map<String, String> _getHeaders() => {
       'Content-Type': 'application/json; charset=UTF-8',
    // This bypasses the Ngrok "Visit Site" warning page automatically
    'ngrok-skip-browser-warning': 'true', 
  };


  // NEW: Sync User with MongoDB
  Future<Map<String, dynamic>> syncUserWithCloud({
    required String email,
    required String googleId,
    required String displayName,
  }) async {
    final endpoint = Uri.parse('$_baseUrl/sync-user');

    try {
      final response = await http
          .post(
            endpoint,
            headers: {'Content-Type': 'application/json; charset=UTF-8'},
            body: jsonEncode({
              'email': email,
              'google_id': googleId,
              'display_name': displayName,
            }),
          )
          .timeout(const Duration(seconds: 7));

      if (response.statusCode == 200) {
        return jsonDecode(
            response.body); // Returns {status: success, is_premium: bool}
      }
      return {'status': 'error', 'reason': 'Backend Sync Failed'};
    } catch (e) {
      return {'status': 'error', 'reason': 'Cloud unreachable'};
    }
  }

  Future<Map<String, dynamic>> analyzeUrl(String url) async {
    final endpoint = Uri.parse('$_baseUrl/analyze');

    print("--- [ApiClient] Transmitting to Quantum Core ---");
    print("Analyzing URL: $url");

    try {
      final response = await http
          .post(
            endpoint,
            headers: {'Content-Type': 'application/json; charset=UTF-8'},
            body: jsonEncode(<String, String>{'url': url}),
          )
          .timeout(const Duration(seconds: 7));

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        return {
          'status': 'error',
          'reason': 'Server rejected the request: ${response.statusCode}',
          'details': {'response_body': response.body}
        };
      }
    } on TimeoutException {
      print("[ApiClient] WARNING: Connection Timed Out. Backend unreachable.");
      return {
        'status': 'error',
        'reason':
            'Connection timeout. Ensure Docker backend is running at $_baseUrl.'
      };
    } on SocketException {
      print("[ApiClient] WARNING: Network Socket Error.");
      return {
        'status': 'error',
        'reason': 'Network Error: Check Wi-Fi connection and backend IP.'
      };
    } catch (e) {
      return {
        'status': 'error',
        'reason': 'An unknown analysis error occurred.'
      };
    }
  }

