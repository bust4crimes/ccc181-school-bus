import 'package:flutter/foundation.dart'
    show kIsWeb, defaultTargetPlatform, TargetPlatform;

const String _dartDefineBaseUrl = String.fromEnvironment('API_BASE_URL');

String get apiBaseUrl {
  if (_dartDefineBaseUrl.isNotEmpty) {
    return _dartDefineBaseUrl;
  }

  if (kIsWeb) {
    return 'http://127.0.0.1:8000';
  }

  switch (defaultTargetPlatform) {
    case TargetPlatform.android:
      return 'http://10.0.2.2:8000';
    case TargetPlatform.iOS:
      return 'http://127.0.0.1:8000';
    case TargetPlatform.macOS:
    case TargetPlatform.windows:
    case TargetPlatform.linux:
      return 'http://127.0.0.1:8000';
    default:
      return 'http://127.0.0.1:8000';
  }
}
