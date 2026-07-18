import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'hatchery/ranch_app.dart';
import 'nest/attr_relay.dart';
import 'nest/coop_gate.dart';
import 'nest/net_pulse.dart';
import 'nest/notice_center.dart';
import 'nest/session_bag.dart';
import 'nest/ua_maker.dart';

// ============================================================
// Cluck Jump — bootstrap
// ============================================================
// Wiring order (do NOT change without reading .cursor/rules/):
//   1. WidgetsFlutterBinding                — required before any plugin call
//   2. Firebase + AppCheck                  — try/catch; the app must boot
//      even before real google-services.json lands, gray gate simply
//      degrades to the offline / farm path
//   3. Orientation whitelist                — all four during boot / gray;
//      the game itself re-locks to portrait once BootHatch chose farm
//   4. Status bar transparent + light icons — loading art is edge-to-edge
//   5. coopWire.priming()                   — builds forged device UA used
//      by BOTH the config HTTP call AND the WebView
//   6. SessionBag.hatch()                   — warms SharedPreferences so
//      BootHatch can synchronously read the persisted route on frame 1
//   7. Bridges are constructed but not spun up here — NoticeCenter and
//      AttrRelay run from inside BootHatch after the UI is up.
// ============================================================

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Firebase + App Check are optional until credentials land. Failure
  // here must NOT block startup.
  try {
    await Firebase.initializeApp();
    await FirebaseAppCheck.instance.activate(
      providerAndroid: kDebugMode
          ? const AndroidDebugProvider()
          : const AndroidPlayIntegrityProvider(),
    );
  } catch (_) {}

  // Loading + WebView need every orientation. The game re-locks to
  // portrait once BootHatch routes into farm mode.
  await SystemChrome.setPreferredOrientations(DeviceOrientation.values);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
  ));

  // Forge UA BEFORE any bridge is created — CoopGate uses it on the
  // first HTTP call.
  await coopWire.priming();

  final SessionBag bag = SessionBag();
  await bag.hatch();

  final NetPulse pulse = NetPulse();
  final AttrRelay relay = AttrRelay();
  final CoopGate gate = CoopGate(bag);
  final NoticeCenter notice = NoticeCenter(bag);

  runApp(RanchApp(
    bag: bag,
    pulse: pulse,
    relay: relay,
    gate: gate,
    notice: notice,
  ));
}

// ─────────────────────────────────────────────────────────────
// Orientation helpers kept here for the existing game screens
// (home_screen.dart / game_screen.dart already import these from
// `../main.dart`).
// ─────────────────────────────────────────────────────────────

Future<void> lockPortrait() {
  return SystemChrome.setPreferredOrientations(<DeviceOrientation>[
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
}

Future<void> allowAllOrientations() {
  return SystemChrome.setPreferredOrientations(DeviceOrientation.values);
}
