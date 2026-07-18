import 'package:flutter/material.dart';

import '../nest/attr_relay.dart';
import '../nest/coop_gate.dart';
import '../nest/net_pulse.dart';
import '../nest/notice_center.dart';
import '../nest/session_bag.dart';
import '../roost/coop_facade.dart';
import 'boot_hatch.dart';

/// Root MaterialApp. Owns the long-lived bridges + hands them to the
/// [BootHatch], which decides gray (WebView) or white (native game).
class RanchApp extends StatelessWidget {
  const RanchApp({
    super.key,
    required this.bag,
    required this.pulse,
    required this.relay,
    required this.gate,
    required this.notice,
  });

  final SessionBag bag;
  final NetPulse pulse;
  final AttrRelay relay;
  final CoopGate gate;
  final NoticeCenter notice;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: CoopFacade.displayName,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'sans-serif',
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFF6A821),
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xFF8FD14F),
      ),
      home: BootHatch(
        bag: bag,
        pulse: pulse,
        relay: relay,
        gate: gate,
        notice: notice,
      ),
    );
  }
}
