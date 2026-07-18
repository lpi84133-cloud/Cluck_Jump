import 'hidden_vault.dart';
import 'public_urls.dart';

// ============================================================
// COOP FACADE — single access point for app-wide constants
// ============================================================
// Identity values are plain; endpoints / credentials resolve lazily
// through the scrambler so plaintext never lands in the binary.
// ============================================================

class CoopFacade {
  CoopFacade._();

  // ── Identity ──
  //
  // These MUST stay in sync with:
  //   • android/app/build.gradle.kts → applicationId + namespace
  //   • android/app/src/main/kotlin/**/MainActivity.kt package
  //   • android/app/src/main/AndroidManifest.xml android:label
  //   • android/app/google-services.json → package_name (once added)
  static const String packageId = 'com.cluckjump.cluckjumpgame';
  static const String marketId = 'com.cluckjump.cluckjumpgame';
  static const String displayName = 'Cluck Jump';

  // iOS App Store numeric id (Android-only build — kept empty).
  static const String storeNumericId = '';

  // ── Resolved endpoints / credentials ──
  static String get gateEndpoint => revealGateUrl();
  static String get attributionKey => revealAttrKey();
  static String get messagingProject => revealFcmProject();

  // ── Public non-sensitive links ──
  static const String privacyUrl = privacyLink;
  static const String helpUrl = supportLink;
  static const String homeUrl = coopSiteHome;

  // ── Timing knobs ──
  // Re-prompt the notification invite this many seconds after Skip
  // (3 days — per gray flow contract).
  static const int noticeCooldown = 3 * 24 * 60 * 60;

  // Delay before retrying AppsFlyer attribution via GCD when the first
  // callback lies about Organic status.
  static const int organicRecheckSec = 5;
}
