import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

class ForceUpdateService {
  static const String platform = 'android';

  static Future<Map<String, dynamic>?> checkForUpdate() async {
    try {
      // Get actual app version from package info
      final packageInfo = await PackageInfo.fromPlatform();
      final appVersion = packageInfo.version; // e.g. "1.0.0"
      final buildNumber = packageInfo.buildNumber; // e.g. "4"
      // Use full version with build number for comparison
      final fullVersion = '$appVersion+$buildNumber';

      debugPrint('App version: $appVersion, build: $buildNumber, full: $fullVersion');

      final baseUrl =
          dotenv.env['API_BASE_URL'] ?? 'https://soapi.accomation.io/api';
      final url = Uri.parse(
          '$baseUrl/app-version/check').replace(queryParameters: {
        'platform': platform,
        'version': fullVersion,
      });
      final response =
          await http.get(url).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
          return data['data'];
        }
      }
    } catch (e) {
      debugPrint('Force update check failed: $e');
    }
    return null;
  }

  static void showUpdateDialog(
      BuildContext context, Map<String, dynamic> updateInfo) {
    final bool forceUpdate = updateInfo['forceUpdate'] ?? false;
    final String message = updateInfo['updateMessage'] ??
        'A new version is available. Please update.';
    final String latestVersion = updateInfo['latestVersion'] ?? '';
    final String storeUrl = updateInfo['storeUrl'] ?? '';

    showDialog(
      context: context,
      barrierDismissible: !forceUpdate,
      builder: (context) => PopScope(
        canPop: !forceUpdate,
        child: Dialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF667EEA), Color(0xFF764BA2)],
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(Icons.system_update,
                      color: Colors.white, size: 32),
                ),
                const SizedBox(height: 16),
                Text(
                  forceUpdate ? 'Update Required' : 'Update Available',
                  style: const TextStyle(
                      fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                if (latestVersion.isNotEmpty)
                  Text(
                    'Version $latestVersion',
                    style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                  ),
                const SizedBox(height: 12),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 14, color: Colors.grey[700]),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => _openStoreUrl(storeUrl),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF667EEA),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text('Update Now',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w600)),
                  ),
                ),
                if (!forceUpdate) ...[
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text('Later',
                        style: TextStyle(color: Colors.grey[600])),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  static Future<void> _openStoreUrl(String storeUrl) async {
    final url = storeUrl.isNotEmpty
        ? storeUrl
        : 'https://play.google.com/store/apps/details?id=com.accomation.salesorder';
    try {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (e) {
      debugPrint('Could not open store URL: $e');
    }
  }
}
