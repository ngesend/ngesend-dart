import 'dart:convert';
import 'dart:typed_data';

const List<int> _k = <int>[
  0x428a2f98,
  0x71374491,
  0xb5c0fbcf,
  0xe9b5dba5,
  0x3956c25b,
  0x59f111f1,
  0x923f82a4,
  0xab1c5ed5,
  0xd807aa98,
  0x12835b01,
  0x243185be,
  0x550c7dc3,
  0x72be5d74,
  0x80deb1fe,
  0x9bdc06a7,
  0xc19bf174,
  0xe49b69c1,
  0xefbe4786,
  0x0fc19dc6,
  0x240ca1cc,
  0x2de92c6f,
  0x4a7484aa,
  0x5cb0a9dc,
  0x76f988da,
  0x983e5152,
  0xa831c66d,
  0xb00327c8,
  0xbf597fc7,
  0xc6e00bf3,
  0xd5a79147,
  0x06ca6351,
  0x14292967,
  0x27b70a85,
  0x2e1b2138,
  0x4d2c6dfc,
  0x53380d13,
  0x650a7354,
  0x766a0abb,
  0x81c2c92e,
  0x92722c85,
  0xa2bfe8a1,
  0xa81a664b,
  0xc24b8b70,
  0xc76c51a3,
  0xd192e819,
  0xd6990624,
  0xf40e3585,
  0x106aa070,
  0x19a4c116,
  0x1e376c08,
  0x2748774c,
  0x34b0bcb5,
  0x391c0cb3,
  0x4ed8aa4a,
  0x5b9cca4f,
  0x682e6ff3,
  0x748f82ee,
  0x78a5636f,
  0x84c87814,
  0x8cc70208,
  0x90befffa,
  0xa4506ceb,
  0xbef9a3f7,
  0xc67178f2,
];

int _rotr32(int x, int n) {
  final v = x & 0xffffffff;
  return ((v >>> n) | ((v << (32 - n)) & 0xffffffff)) & 0xffffffff;
}

/// Computes a 32-byte SHA-256 digest with zero external dependencies.
Uint8List sha256Bytes(List<int> message) {
  var h0 = 0x6a09e667;
  var h1 = 0xbb67ae85;
  var h2 = 0x3c6ef372;
  var h3 = 0xa54ff53a;
  var h4 = 0x510e527f;
  var h5 = 0x9b05688c;
  var h6 = 0x1f83d9ab;
  var h7 = 0x5be0cd19;

  final msgLen = message.length;
  final bitLen = msgLen * 8;
  final paddedLen = ((msgLen + 9 + 63) ~/ 64) * 64;
  final padded = Uint8List(paddedLen);
  padded.setRange(0, msgLen, message);
  padded[msgLen] = 0x80;

  final view = ByteData.sublistView(padded);
  final hiBits = (bitLen ~/ 0x100000000) & 0xffffffff;
  final loBits = bitLen & 0xffffffff;
  view.setUint32(paddedLen - 8, hiBits, Endian.big);
  view.setUint32(paddedLen - 4, loBits, Endian.big);

  final w = Uint32List(64);

  for (var offset = 0; offset < paddedLen; offset += 64) {
    for (var i = 0; i < 16; i++) {
      w[i] = view.getUint32(offset + i * 4, Endian.big);
    }
    for (var i = 16; i < 64; i++) {
      final w15 = w[i - 15];
      final w2 = w[i - 2];
      final s0 = _rotr32(w15, 7) ^ _rotr32(w15, 18) ^ (w15 >>> 3);
      final s1 = _rotr32(w2, 17) ^ _rotr32(w2, 19) ^ (w2 >>> 10);
      w[i] = (w[i - 16] + s0 + w[i - 7] + s1) & 0xffffffff;
    }

    var a = h0;
    var b = h1;
    var c = h2;
    var d = h3;
    var e = h4;
    var f = h5;
    var g = h6;
    var h = h7;

    for (var i = 0; i < 64; i++) {
      final bigS1 = _rotr32(e, 6) ^ _rotr32(e, 11) ^ _rotr32(e, 25);
      final ch = ((e & f) ^ (((~e) & 0xffffffff) & g)) & 0xffffffff;
      final temp1 = (h + bigS1 + ch + _k[i] + w[i]) & 0xffffffff;
      final bigS0 = _rotr32(a, 2) ^ _rotr32(a, 13) ^ _rotr32(a, 22);
      final maj = ((a & b) ^ (a & c) ^ (b & c)) & 0xffffffff;
      final temp2 = (bigS0 + maj) & 0xffffffff;

      h = g;
      g = f;
      f = e;
      e = (d + temp1) & 0xffffffff;
      d = c;
      c = b;
      b = a;
      a = (temp1 + temp2) & 0xffffffff;
    }

    h0 = (h0 + a) & 0xffffffff;
    h1 = (h1 + b) & 0xffffffff;
    h2 = (h2 + c) & 0xffffffff;
    h3 = (h3 + d) & 0xffffffff;
    h4 = (h4 + e) & 0xffffffff;
    h5 = (h5 + f) & 0xffffffff;
    h6 = (h6 + g) & 0xffffffff;
    h7 = (h7 + h) & 0xffffffff;
  }

  final out = Uint8List(32);
  final outView = ByteData.sublistView(out);
  outView.setUint32(0, h0, Endian.big);
  outView.setUint32(4, h1, Endian.big);
  outView.setUint32(8, h2, Endian.big);
  outView.setUint32(12, h3, Endian.big);
  outView.setUint32(16, h4, Endian.big);
  outView.setUint32(20, h5, Endian.big);
  outView.setUint32(24, h6, Endian.big);
  outView.setUint32(28, h7, Endian.big);
  return out;
}

/// Computes a 32-byte HMAC-SHA256 MAC with zero external dependencies.
Uint8List hmacSha256Bytes(List<int> keyBytes, List<int> messageBytes) {
  const blockSize = 64;
  final normalizedKey =
      keyBytes.length > blockSize ? sha256Bytes(keyBytes) : keyBytes;
  final keyBlock = Uint8List(blockSize);
  keyBlock.setRange(0, normalizedKey.length, normalizedKey);

  final ipad = Uint8List(blockSize + messageBytes.length);
  final opad = Uint8List(blockSize + 32);

  for (var i = 0; i < blockSize; i++) {
    final kb = keyBlock[i];
    ipad[i] = kb ^ 0x36;
    opad[i] = kb ^ 0x5c;
  }
  ipad.setRange(blockSize, blockSize + messageBytes.length, messageBytes);
  final innerHash = sha256Bytes(ipad);
  opad.setRange(blockSize, blockSize + 32, innerHash);
  return sha256Bytes(opad);
}

/// Computes Base64-encoded HMAC-SHA256 signature for UTF-8 [secret] and [content].
String hmacSha256Base64(String secret, String content) {
  final mac = hmacSha256Bytes(utf8.encode(secret), utf8.encode(content));
  return base64Encode(mac);
}

/// Compares two strings in constant time with respect to UTF-8 byte values.
bool timingSafeEqualStrings(String a, String b) {
  final aBytes = utf8.encode(a);
  final bBytes = utf8.encode(b);
  if (aBytes.length != bBytes.length) {
    return false;
  }
  var diff = 0;
  for (var i = 0; i < aBytes.length; i++) {
    diff |= aBytes[i] ^ bBytes[i];
  }
  return diff == 0;
}
