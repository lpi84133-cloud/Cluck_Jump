import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';

// ============================================================
// NET PULSE — connectivity + real reachability check
// ============================================================
// `connectivity_plus` alone can lie (VPN toggling, captive portals,
// airplane-mode racing). NetPulse also performs a DNS probe against
// a couple of high-availability hosts before declaring the device
// "reachable". A 7-second timeout is used because real disconnected
// networks throw SocketException instantly, so the longer wait is free.
//
// VPN interfaces are treated as valid connectivity — see
// .cursor/rules/gray_part_pitfalls.md §3.
// ============================================================

const Set<ConnectivityResult> _liveAdapters = <ConnectivityResult>{
  ConnectivityResult.wifi,
  ConnectivityResult.mobile,
  ConnectivityResult.ethernet,
  ConnectivityResult.vpn,
  ConnectivityResult.bluetooth,
  ConnectivityResult.other,
};

class NetPulse {
  NetPulse({Connectivity? probe})
      : _probe = probe ?? Connectivity();

  final Connectivity _probe;

  Future<bool> checkAlive() async {
    final List<ConnectivityResult> now = await _probe.checkConnectivity();
    if (!now.any(_liveAdapters.contains)) return false;

    // Two candidates so a single DNS server hiccup doesn't false-negative.
    for (final String host in const <String>[
      'one.one.one.one',
      'dns.google',
    ]) {
      try {
        final List<InternetAddress> res = await InternetAddress.lookup(host)
            .timeout(const Duration(seconds: 7));
        if (res.isNotEmpty && res.first.rawAddress.isNotEmpty) {
          return true;
        }
      } catch (_) {
        continue;
      }
    }
    return false;
  }

  Stream<List<ConnectivityResult>> get shifts =>
      _probe.onConnectivityChanged;
}
