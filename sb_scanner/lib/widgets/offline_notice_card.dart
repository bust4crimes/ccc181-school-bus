import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../theme/clay_theme.dart';

/// Helper that detects socket, HTTP client, timeout, DNS/host lookup,
/// and connection-refused errors.
bool isOfflineError(Object? error) {
  if (error == null) return false;

  if (error is SocketException) return true;
  if (error is http.ClientException) return true;
  if (error is TimeoutException) return true;

  final str = error.toString().toLowerCase();
  if (str.contains('socketexception') ||
      str.contains('clientexception') ||
      str.contains('timeoutexception') ||
      str.contains('timed out') ||
      str.contains('failed host lookup') ||
      str.contains('connection refused') ||
      str.contains('network is unreachable') ||
      str.contains('no address associated with hostname') ||
      str.contains('connection reset') ||
      str.contains('software caused connection abort')) {
    return true;
  }

  return false;
}

class OfflineNoticeCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final VoidCallback? onRetry;
  final EdgeInsetsGeometry? margin;

  const OfflineNoticeCard({
    super.key,
    this.title = "Sorry, you're offline",
    this.subtitle = "Can't reach the campus bus server right now.",
    this.onRetry,
    this.margin,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: margin ?? const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: ClayColors.badTint,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: ClayColors.bad, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const Icon(Icons.wifi_off_rounded, color: ClayColors.bad, size: 28),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: ClayColors.bad,
                  ),
                ),
              ),
            ],
          ),
          if (subtitle.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              subtitle,
              style: const TextStyle(
                color: ClayColors.text,
                fontSize: 14,
              ),
            ),
          ],
          if (onRetry != null) ...[
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: ClayColors.bad,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                icon: const Icon(Icons.refresh),
                label: const Text('Try Again'),
                onPressed: onRetry,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
