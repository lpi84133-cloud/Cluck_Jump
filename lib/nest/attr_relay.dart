import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:appsflyer_sdk/appsflyer_sdk.dart';
import 'package:flutter/foundation.dart';

import '../roost/coop_facade.dart';
import '../roost/hidden_vault.dart';
import 'ua_maker.dart';

// ============================================================
// ATTR RELAY — AppsFlyer install attribution + deep links
// ============================================================
// Collects the install conversion payload, the deep-link click event
// and the app-open attribution, then folds them into the gate request
// body per the contract in `.cursor/rules/android_gray_guide.md`
// §"Config Request Contract".
//
// Organic false-positive guard: AppsFlyer sometimes fires
// `af_status == "Organic"` for genuinely paid installs. When that
// happens the relay waits [organicRecheckSec] seconds and re-queries
// the GCD endpoint for the real attribution.
//
// When no dev key is present yet (empty encoded byte array), the relay
// short-circuits: the install-data future completes immediately with an
// empty map so the flow doesn't stall for 30 s before falling back to
// the game.
// ============================================================

class AttrRelay {
  AppsflyerSdk? _sdk;

  Map<String, dynamic>? _installPayload;
  Map<String, dynamic>? _deepLinkPayload;
  Map<String, dynamic>? _resumePayload;

  final Completer<Map<String, dynamic>> _installReady =
      Completer<Map<String, dynamic>>();
  final Completer<void> _deepLinkReady = Completer<void>();

  bool _running = false;

  /// Initialises the SDK and wires callbacks. Safe to call once.
  Future<void> ignite() async {
    if (_running) return;
    _running = true;

    final String devKey = CoopFacade.attributionKey;
    if (devKey.isEmpty) {
      _finishInstall(<String, dynamic>{});
      _finishDeepLink();
      return;
    }

    final AppsFlyerOptions options = AppsFlyerOptions(
      afDevKey: devKey,
      appId: CoopFacade.storeNumericId,
      showDebug: kDebugMode,
      timeToWaitForATTUserAuthorization: 10,
    );

    final AppsflyerSdk sdk = AppsflyerSdk(options);
    _sdk = sdk;

    sdk.onInstallConversionData((dynamic res) async {
      final Map<String, dynamic> payload = _flatten(res);
      final String? status = payload['af_status']?.toString();
      if (status == 'Organic') {
        await Future<void>.delayed(
          Duration(seconds: CoopFacade.organicRecheckSec),
        );
        final Map<String, dynamic>? recheck = await _refreshViaGcd();
        _installPayload = recheck ?? payload;
      } else {
        _installPayload = payload;
      }
      _finishInstall(_installPayload ?? <String, dynamic>{});
    });

    sdk.onAppOpenAttribution((dynamic res) {
      _resumePayload = _flatten(res);
    });

    sdk.onDeepLinking((DeepLinkResult r) {
      final Map<String, dynamic>? click = r.deepLink?.clickEvent;
      if (click != null) {
        _deepLinkPayload = Map<String, dynamic>.from(click);
      }
      _finishDeepLink();
    });

    try {
      await sdk.initSdk(
        registerConversionDataCallback: true,
        registerOnAppOpenAttributionCallback: true,
        registerOnDeepLinkingCallback: true,
      );
    } catch (_) {
      _finishInstall(<String, dynamic>{});
      _finishDeepLink();
    }
  }

  Future<Map<String, dynamic>> awaitInstall({int seconds = 30}) {
    return _installReady.future.timeout(
      Duration(seconds: seconds),
      onTimeout: () => <String, dynamic>{},
    );
  }

  Future<void> awaitDeepLink() {
    return _deepLinkReady.future
        .timeout(const Duration(seconds: 5), onTimeout: () {});
  }

  Future<String?> deviceUid() async {
    if (_sdk == null) return null;
    try {
      return await _sdk!.getAppsFlyerUID();
    } catch (_) {
      return null;
    }
  }

  /// Builds the flat merged JSON body for the gate POST.
  Future<Map<String, dynamic>> buildGateBody({
    required String locale,
    String? pushToken,
  }) async {
    final Map<String, dynamic> body = <String, dynamic>{};

    if (_installPayload != null) body.addAll(_installPayload!);
    _deepLinkPayload
        ?.forEach((String k, dynamic v) => body.putIfAbsent(k, () => v));
    _resumePayload
        ?.forEach((String k, dynamic v) => body.putIfAbsent(k, () => v));

    body['af_id'] = await deviceUid() ?? '';
    body['bundle_id'] = CoopFacade.packageId;
    body['os'] = Platform.isAndroid ? 'Android' : 'iOS';
    body['store_id'] = CoopFacade.marketId;
    body['locale'] = locale;

    if (pushToken != null && pushToken.isNotEmpty) {
      body['push_token'] = pushToken;
    }
    final String proj = CoopFacade.messagingProject;
    if (proj.isNotEmpty) {
      body['firebase_project_id'] = proj;
    }

    if (kDebugMode) {
      debugPrint('[AttrRelay] gate body: ${jsonEncode(body)}');
    }
    return body;
  }

  Future<Map<String, dynamic>?> _refreshViaGcd() async {
    try {
      final String? deviceId = await deviceUid();
      if (deviceId == null) return null;
      final String appId = Platform.isIOS
          ? CoopFacade.storeNumericId
          : CoopFacade.packageId;
      final String url = forgeGcdUrl(appId, deviceId);
      if (url.isEmpty) return null;

      final dynamic res = await coopWire.get(
        Uri.parse(url),
        headers: <String, String>{
          'authorization': 'Bearer ${CoopFacade.attributionKey}',
        },
      ).timeout(const Duration(seconds: 10));

      if (res.statusCode == 200) {
        return jsonDecode(res.body) as Map<String, dynamic>;
      }
    } catch (_) {}
    return null;
  }

  void _finishInstall(Map<String, dynamic> data) {
    if (!_installReady.isCompleted) _installReady.complete(data);
  }

  void _finishDeepLink() {
    if (!_deepLinkReady.isCompleted) _deepLinkReady.complete();
  }

  static Map<String, dynamic> _flatten(dynamic res) {
    if (res is! Map) return <String, dynamic>{};
    final dynamic inner = res['payload'] ?? res['data'] ?? res;
    if (inner is Map) {
      return inner.map(
        (dynamic k, dynamic v) =>
            MapEntry<String, dynamic>(k.toString(), v),
      );
    }
    return <String, dynamic>{};
  }
}
