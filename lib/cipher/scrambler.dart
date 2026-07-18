import 'dart:typed_data';

// ============================================================
// SCRAMBLER — per-project keystream string hider (Cluck Jump)
// ============================================================
// Sensitive strings (config endpoint, attribution key, messaging id,
// user-agent fragments) live as encoded byte lists — never as plaintext
// literals in the compiled binary.
//
// Scheme:
//   1. A seed phrase feeds an FNV-1a 32-bit hash.
//   2. That hash seeds an xorshift32 generator that produces a
//      [_ringSize]-byte keystream (high byte of each state).
//   3. Every output byte = input ^ ring[i % len] ^ ((i * 7) & 0xFF).
//      The positional XOR makes identical plaintext bytes encode
//      differently depending on their offset — plus the *7 multiplier
//      is Cluck-Jump specific (template uses `i & 0xFF`) so identical
//      strings encoded with the SAME seed still produce different
//      byte sequences vs. any other project built from that template.
//
// The transform is symmetric — [tool/pack_secrets.dart] uses the exact
// same routine to encode.
//
// [FINGERPRINT] Do not reuse `_seedPhrase` / `_ringSize` in any other
// project. After changing either constant, re-run
// `dart run tool/pack_secrets.dart` and paste the fresh byte arrays
// into `lib/roost/hidden_vault.dart`.
// ============================================================

// Fresh 12-char opaque phrase, unique to Cluck Jump.
const String _seedPhrase = 'q7\$Cl2Rn!x9F';

// Ring length — deliberately different from the template's 24.
const int _ringSize = 33;

Uint8List _forgeRing() {
  int hash = 0x811C9DC5;
  for (final int c in _seedPhrase.codeUnits) {
    hash = (hash ^ c) & 0xFFFFFFFF;
    hash = (hash * 0x01000193) & 0xFFFFFFFF;
  }
  int state = hash == 0 ? 0x9E3779B9 : hash;
  final Uint8List ring = Uint8List(_ringSize);
  for (int i = 0; i < _ringSize; i++) {
    state ^= (state << 13) & 0xFFFFFFFF;
    state ^= state >> 17;
    state ^= (state << 5) & 0xFFFFFFFF;
    state &= 0xFFFFFFFF;
    ring[i] = (state >> 16) & 0xFF;
  }
  return ring;
}

final Uint8List _ring = _forgeRing();

/// Decodes an encoded byte list back into the original string.
/// Returns "" for empty input — this is the safe path the app takes
/// until real credentials are packed via tool/pack_secrets.dart.
String liftVeil(List<int> shrouded) {
  if (shrouded.isEmpty) return '';
  final Uint8List out = Uint8List(shrouded.length);
  for (int i = 0; i < shrouded.length; i++) {
    out[i] = (shrouded[i] ^ _ring[i % _ringSize] ^ ((i * 7) & 0xFF)) & 0xFF;
  }
  return String.fromCharCodes(out);
}
