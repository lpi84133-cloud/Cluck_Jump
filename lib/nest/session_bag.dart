import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../deal/coop_mode.dart';

// ============================================================
// SESSION BAG — persistence for gray-flow flags + secure URLs
// ============================================================
// Plain-text flags live in SharedPreferences; URLs live in encrypted
// FlutterSecureStorage. Storage keys are intentionally short/neutral so
// they say nothing meaningful if someone dumps prefs.
// ============================================================

class SessionBag {
  SessionBag({FlutterSecureStorage? sealed})
      : _sealed = sealed ?? const FlutterSecureStorage();

  static const String _kMode = 'coop_route_v2';
  static const String _kCachedLink = 'cx_bundle';
  static const String _kLinkTtl = 'cx_stamp';
  static const String _kNoticeCooldown = 'notice_open_at';
  static const String _kNoticeAllowed = 'notice_ok';
  static const String _kNoticeOsShut = 'notice_os_shut';
  static const String _kPendingLink = 'px_bundle';

  late final SharedPreferences _plain;
  final FlutterSecureStorage _sealed;

  Future<void> hatch() async {
    _plain = await SharedPreferences.getInstance();
  }

  // ── Route mode ──
  CoopMode readRoute() => CoopMode.decode(_plain.getString(_kMode));

  Future<void> writeRoute(CoopMode mode) =>
      _plain.setString(_kMode, mode.encode());

  // ── Cached content link (sealed) ──
  Future<String?> readCachedLink() => _sealed.read(key: _kCachedLink);

  Future<void> writeCachedLink(String link) =>
      _sealed.write(key: _kCachedLink, value: link);

  int? readLinkTtl() => _plain.getInt(_kLinkTtl);

  Future<void> writeLinkTtl(int unixSeconds) =>
      _plain.setInt(_kLinkTtl, unixSeconds);

  bool linkExpired() {
    final int? t = readLinkTtl();
    if (t == null) return true;
    return _epoch() >= t;
  }

  // ── Notification permission state ──
  bool isNoticeAllowed() => _plain.getBool(_kNoticeAllowed) ?? false;

  Future<void> writeNoticeAllowed(bool value) =>
      _plain.setBool(_kNoticeAllowed, value);

  /// True once the OS "notification permission" dialog was denied — Android
  /// won't show it again, so the invite screen must stop looping.
  bool isNoticeOsShut() => _plain.getBool(_kNoticeOsShut) ?? false;

  Future<void> markNoticeOsShut() =>
      _plain.setBool(_kNoticeOsShut, true);

  int? readNoticeCooldown() => _plain.getInt(_kNoticeCooldown);

  Future<void> writeNoticeCooldown(int unixSeconds) =>
      _plain.setInt(_kNoticeCooldown, unixSeconds);

  /// Decides whether the notification-invite screen should be shown before
  /// entering the WebView.
  bool shouldOfferNotice() {
    if (isNoticeAllowed()) return false;
    if (isNoticeOsShut()) return false;
    final int? at = readNoticeCooldown();
    if (at == null) return true;
    return _epoch() >= at;
  }

  // ── One-time push link (sealed) ──
  Future<void> stashPendingLink(String? link) async {
    if (link == null) {
      await _sealed.delete(key: _kPendingLink);
    } else {
      await _sealed.write(key: _kPendingLink, value: link);
    }
  }

  Future<String?> takePendingLink() async {
    final String? link = await _sealed.read(key: _kPendingLink);
    if (link != null) await _sealed.delete(key: _kPendingLink);
    return link;
  }

  static int _epoch() =>
      DateTime.now().millisecondsSinceEpoch ~/ 1000;
}
