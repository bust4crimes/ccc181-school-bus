import 'package:flutter/foundation.dart'
    show kIsWeb, defaultTargetPlatform, TargetPlatform;

const String _dartDefineBaseUrl = String.fromEnvironment('API_BASE_URL');
const String _defaultCloudBaseUrl = 'https://ccc181-school-bus.onrender.com';

String get apiBaseUrl {
  if (_dartDefineBaseUrl.isNotEmpty) {
    return _dartDefineBaseUrl;
  }

  if (kIsWeb) {
    return _defaultCloudBaseUrl;
  }

  switch (defaultTargetPlatform) {
    case TargetPlatform.android:
    case TargetPlatform.iOS:
    case TargetPlatform.macOS:
    case TargetPlatform.windows:
    case TargetPlatform.linux:
    case TargetPlatform.fuchsia:
      return _defaultCloudBaseUrl;
  }
}
