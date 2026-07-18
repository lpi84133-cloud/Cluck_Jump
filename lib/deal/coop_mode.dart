/// Which surface Cluck Jump locked onto for this install.
///
/// - [portal] → previously routed into the WebView (gray path).
/// - [farm]   → previously routed into the native game (white path).
/// - [fresh]  → first launch, gate has not decided yet.
enum CoopMode {
  portal,
  farm,
  fresh;

  static CoopMode decode(String? raw) {
    switch (raw) {
      case 'portal':
        return CoopMode.portal;
      case 'farm':
        return CoopMode.farm;
      default:
        return CoopMode.fresh;
    }
  }

  String encode() => name;
}
