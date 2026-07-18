import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:http/http.dart' as http;

import '../roost/hidden_vault.dart';

// ============================================================
// UA MAKER — HTTP client cloaked in a real device user-agent
// ============================================================
// Outgoing requests (gate POST, GCD retry, push image fetch) and the
// WebView share one user-agent string that mimics the running device's
// Chrome. Flutter's default UA would be an obvious fingerprint.
//
// Chrome / WebKit version fragments come from `roost/hidden_vault.dart`,
// which is populated by `tool/pack_secrets.dart`.
// ============================================================

class MaskedClient extends http.BaseClient {
  final http.Client _inner = http.Client();
  String _ua = 'Mozilla/5.0';

  String get userAgent => _ua;

  /// Reads device info and assembles the user-agent. Call once from main().
  Future<void> priming() async {
    final String chrome = _orElse(revealChromeVer(), '149.0.7712.87');
    final String webkit = _orElse(revealWebkitVer(), '537.36');

    try {
      final DeviceInfoPlugin probe = DeviceInfoPlugin();
      if (Platform.isAndroid) {
        final AndroidDeviceInfo a = await probe.androidInfo;
        final String tag = a.display.isNotEmpty ? a.display : a.id;
        _ua = 'Mozilla/5.0 (Linux; Android ${a.version.release}; '
            '${a.brand} ${a.model} Build/$tag) '
            'AppleWebKit/$webkit (KHTML, like Gecko) '
            'Chrome/$chrome Mobile Safari/$webkit';
      }
    } catch (_) {
      _ua = 'Mozilla/5.0 (Linux; Android 14; Pixel 8 Build/UP1A.231005.007) '
          'AppleWebKit/$webkit (KHTML, like Gecko) '
          'Chrome/$chrome Mobile Safari/$webkit';
    }
  }

  static String _orElse(String value, String fallback) =>
      value.isNotEmpty ? value : fallback;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    request.headers.putIfAbsent('User-Agent', () => _ua);
    return _inner.send(request);
  }

  @override
  void close() => _inner.close();
}

/// Shared HTTP client used by every networking bridge in Cluck Jump.
final MaskedClient coopWire = MaskedClient();
