import 'dart:typed_data';

/// A growable, big-endian binary writer for assembling sfnt (TrueType) data.
///
/// All multi-byte values are written most-significant-byte first, as required
/// by the OpenType/TrueType specification. The writer grows automatically as
/// bytes are appended; call [toBytes] to obtain the accumulated result.
class ByteWriter {
  final BytesBuilder _builder = BytesBuilder(copy: false);

  /// The number of bytes written so far.
  int get length => _builder.length;

  /// Appends a single unsigned byte. Only the low 8 bits of [value] are used.
  void writeUint8(int value) {
    _builder.addByte(value & 0xFF);
  }

  /// Appends a 16-bit unsigned integer (big-endian).
  void writeUint16(int value) {
    _builder
      ..addByte((value >> 8) & 0xFF)
      ..addByte(value & 0xFF);
  }

  /// Appends a 16-bit signed integer (big-endian, two's complement).
  void writeInt16(int value) {
    writeUint16(value & 0xFFFF);
  }

  /// Appends a 32-bit unsigned integer (big-endian).
  void writeUint32(int value) {
    _builder
      ..addByte((value >> 24) & 0xFF)
      ..addByte((value >> 16) & 0xFF)
      ..addByte((value >> 8) & 0xFF)
      ..addByte(value & 0xFF);
  }

  /// Appends a 32-bit signed integer (big-endian, two's complement).
  void writeInt32(int value) {
    writeUint32(value & 0xFFFFFFFF);
  }

  /// Appends a 4-byte ASCII table tag (e.g. `'head'`).
  ///
  /// [tag] must be exactly four characters long; shorter tags are padded with
  /// spaces and longer tags are truncated to keep the field width fixed.
  void writeTag(String tag) {
    final String padded = tag.padRight(4).substring(0, 4);
    for (final int unit in padded.codeUnits) {
      _builder.addByte(unit & 0xFF);
    }
  }

  /// Appends a `Fixed` (16.16) value built from [whole] and [fraction] parts.
  void writeFixed(int whole, int fraction) {
    writeUint16(whole);
    writeUint16(fraction);
  }

  /// Appends a `LONGDATETIME` value (seconds since the TrueType epoch).
  ///
  /// Dart `int` is 64-bit, so the value is written as a single 8-byte field.
  void writeLongDateTime(int seconds) {
    _builder
      ..addByte((seconds >> 56) & 0xFF)
      ..addByte((seconds >> 48) & 0xFF)
      ..addByte((seconds >> 40) & 0xFF)
      ..addByte((seconds >> 32) & 0xFF)
      ..addByte((seconds >> 24) & 0xFF)
      ..addByte((seconds >> 16) & 0xFF)
      ..addByte((seconds >> 8) & 0xFF)
      ..addByte(seconds & 0xFF);
  }

  /// Appends the raw [bytes] verbatim.
  void writeBytes(List<int> bytes) {
    _builder.add(bytes);
  }

  /// Appends zero bytes until [length] is a multiple of four.
  void padTo4() {
    while (_builder.length % 4 != 0) {
      _builder.addByte(0);
    }
  }

  /// Returns a copy of everything written so far.
  Uint8List toBytes() => _builder.toBytes();

  /// Computes the TrueType table checksum of [data].
  ///
  /// The checksum is the sum of the data interpreted as a sequence of 32-bit
  /// big-endian unsigned integers, taken modulo 2^32. Data that is not a
  /// multiple of four bytes is treated as if padded with trailing zero bytes.
  static int tableChecksum(Uint8List data) {
    int sum = 0;
    final int fullWords = data.length ~/ 4;
    for (int i = 0; i < fullWords; i++) {
      final int offset = i * 4;
      final int word = (data[offset] << 24) |
          (data[offset + 1] << 16) |
          (data[offset + 2] << 8) |
          data[offset + 3];
      sum = (sum + word) & 0xFFFFFFFF;
    }
    final int remainder = data.length % 4;
    if (remainder != 0) {
      int word = 0;
      for (int i = 0; i < 4; i++) {
        final int offset = fullWords * 4 + i;
        word = (word << 8) | (offset < data.length ? data[offset] : 0);
      }
      sum = (sum + word) & 0xFFFFFFFF;
    }
    return sum;
  }
}
