import '../cipher/scrambler.dart';

// ============================================================
// HIDDEN VAULT — scrambled endpoints & credentials
// ============================================================
// Every value below is a keystream-encoded byte list produced by
// `dart run tool/pack_secrets.dart`. Plaintext must NEVER appear
// as a string literal in this file.
//
// On a fresh app arrays for credentials still to be provided (AppsFlyer
// key, Firebase project id) are empty on purpose. Empty input → the
// scrambler returns "" → the gate call fails → the app falls back to
// the native game. This is intentional so the app is buildable and
// reviewer-friendly before the manager delivers the missing keys.
// ============================================================

// configEndpoint  <= "https://cluckjummp.com/config.php"
const List<int> _configEndpoint = <int>[
  139, 201, 255, 153, 49, 110, 20, 150, 34, 69, 190, 145, 21, 37, 5, 116, 152,
  254, 67, 30, 116, 254, 145, 98, 39, 165, 159, 23, 226, 113, 16, 117, 147,
];

// gcdBase  <= "https://gcdsdk.appsflyer.com/install_data/v4.0/"
const List<int> _gcdBase = <int>[
  139, 201, 255, 153, 49, 110, 20, 150, 38, 74, 175, 129, 26, 36, 94, 120, 133,
  254, 30, 27, 119, 234, 219, 115, 102, 168, 150, 19, 170, 54, 14, 110, 151,
  101, 56, 28, 95, 57, 28, 116, 241, 73, 70, 148, 165, 33, 121,
];

// chromeVersion  <= "149.0.7712.87"  (Cluck Jump unique build)
const List<int> _chromeVersion = <int>[
  210, 137, 178, 199, 114, 122, 12, 142, 112, 27, 229, 202, 73,
];

// webkitVersion  <= "537.36"
const List<int> _webkitVersion = <int>[
  214, 142, 188, 199, 113, 98,
];

// AppsFlyer Dev Key.
const List<int> _attributionKey = <int>[
  178, 197, 233, 222, 32, 102, 107, 255, 21, 76, 185, 160, 8, 122, 69, 124, 141,
  251, 46, 73, 85, 212,
];

// Firebase project id — matches project_info.project_id in google-services.json.
const List<int> _messagingProject = <int>[
  128, 209, 254, 138, 41, 121, 81, 204, 44, 89, 230, 196, 31, 118, 64, 122,
];

String revealGateUrl() => liftVeil(_configEndpoint);
String revealAttrKey() => liftVeil(_attributionKey);
String revealFcmProject() => liftVeil(_messagingProject);
String revealChromeVer() => liftVeil(_chromeVersion);
String revealWebkitVer() => liftVeil(_webkitVersion);

/// Builds the GCD (Get Conversion Data) refresh URL when AppsFlyer
/// reports a suspiciously "Organic" install. Returns "" until the GCD
/// base URL and attribution key are both populated.
String forgeGcdUrl(String appId, String deviceId) {
  final String base = liftVeil(_gcdBase);
  final String key = revealAttrKey();
  if (base.isEmpty || key.isEmpty) return '';
  return '$base$appId?devkey=$key&device_id=$deviceId';
}
