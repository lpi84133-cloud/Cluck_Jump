// ignore_for_file: avoid_print
// ============================================================
// PACK SECRETS — encodes plaintext into scrambler byte arrays
// ============================================================
// Mirrors lib/cipher/scrambler.dart exactly. Run with:
//   dart run tool/pack_secrets.dart
// then paste the printed arrays into lib/roost/hidden_vault.dart.
//
// ⚠️ Always run via `dart run` (native 64-bit ints). Never port this
//    to PowerShell — it overflows at 32 bits and corrupts bytes.
//
// Keep [seedPhrase] / [ringSize] identical to scrambler.dart.
// ============================================================

const String seedPhrase = r'q7$Cl2Rn!x9F';
const int ringSize = 33;

List<int> _forgeRing() {
  int hash = 0x811C9DC5;
  for (final int c in seedPhrase.codeUnits) {
    hash = (hash ^ c) & 0xFFFFFFFF;
    hash = (hash * 0x01000193) & 0xFFFFFFFF;
  }
  int state = hash == 0 ? 0x9E3779B9 : hash;
  final List<int> ring = List<int>.filled(ringSize, 0);
  for (int i = 0; i < ringSize; i++) {
    state ^= (state << 13) & 0xFFFFFFFF;
    state ^= state >> 17;
    state ^= (state << 5) & 0xFFFFFFFF;
    state &= 0xFFFFFFFF;
    ring[i] = (state >> 16) & 0xFF;
  }
  return ring;
}

final List<int> ring = _forgeRing();

List<int> pack(String plain) {
  final List<int> bytes = plain.codeUnits;
  final List<int> out = List<int>.filled(bytes.length, 0);
  for (int i = 0; i < bytes.length; i++) {
    out[i] = (bytes[i] ^ ring[i % ringSize] ^ ((i * 7) & 0xFF)) & 0xFF;
  }
  return out;
}

void emit(String label, String plain) {
  if (plain.isEmpty) {
    print('// $label — (empty, fill in later)');
    print('const <int>[];\n');
    return;
  }
  final List<int> packed = pack(plain);
  print('// $label  <= "$plain"');
  print('const <int>[${packed.join(', ')}],\n');
}

void main() {
  // ── Fill in plaintext, then run this script ──
  const String configEndpoint = 'https://cluckjummp.com/config.php';
  const String gcdBase = 'https://gcdsdk.appsflyer.com/install_data/v4.0/';

  // Chrome UA — Cluck Jump unique build/patch.
  // Format: 149.0.<7500-7900>.<10-250>
  const String chromeVersion = '149.0.7712.87';
  const String webkitVersion = '537.36';

  // AppsFlyer dev key + Firebase project id (source of truth for FCM).
  const String attributionKey = 'Qxb7b2PFTerRv55exuC4NG';
  const String messagingProject = 'cluck-jump-6a90c';

  print('=== Cluck Jump pack_secrets ===\n');
  emit('configEndpoint', configEndpoint);
  emit('gcdBase', gcdBase);
  emit('chromeVersion', chromeVersion);
  emit('webkitVersion', webkitVersion);
  emit('attributionKey', attributionKey);
  emit('messagingProject', messagingProject);
}
