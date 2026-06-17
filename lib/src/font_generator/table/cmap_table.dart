import 'dart:typed_data';

import 'package:mrx_icon_font_gen/src/font_generator/io/byte_writer.dart';

/// A contiguous run of code points mapping to a contiguous run of glyph ids.
class _Segment {
  _Segment(this.startCode, this.endCode, this.startGlyph);

  final int startCode;
  int endCode;
  final int startGlyph;

  /// `glyph = code + idDelta`, taken modulo 65536.
  int get idDelta => (startGlyph - startCode) & 0xFFFF;
}

/// Builds the `cmap` (character-to-glyph mapping) table.
///
/// Emits a single format-4 subtable referenced by two encoding records —
/// Windows Unicode BMP (3/1) and Unicode BMP (0/3) — which covers the renderers
/// this tool targets.
class CmapTable {
  /// The OpenType tag for this table.
  String get tag => 'cmap';

  /// Mapping from Unicode code point to glyph id.
  final Map<int, int> codePointToGlyphId;

  /// Creates a [CmapTable].
  CmapTable({
    required this.codePointToGlyphId,
  });

  /// Returns the encoded `cmap` table bytes.
  Uint8List encode() {
    final Uint8List subtable = _encodeFormat4();
    final ByteWriter writer = ByteWriter()
      ..writeUint16(0) // version
      ..writeUint16(2); // numTables
    const int subtableOffset = 4 + 8 * 2;
    writer
      ..writeUint16(3) // platformID: Windows
      ..writeUint16(1) // encodingID: Unicode BMP
      ..writeUint32(subtableOffset)
      ..writeUint16(0) // platformID: Unicode
      ..writeUint16(3) // encodingID: Unicode BMP
      ..writeUint32(subtableOffset)
      ..writeBytes(subtable);
    return writer.toBytes();
  }

  Uint8List _encodeFormat4() {
    final List<int> codes = codePointToGlyphId.keys.toList()..sort();
    final List<_Segment> segments = [];
    for (final int code in codes) {
      final int glyph = codePointToGlyphId[code]!;
      final _Segment? last = segments.isEmpty ? null : segments.last;
      if (last != null &&
          code == last.endCode + 1 &&
          glyph == last.startGlyph + (code - last.startCode)) {
        last.endCode = code;
      } else {
        segments.add(_Segment(code, code, glyph));
      }
    }
    // Required terminating segment: maps 0xFFFF to glyph 0 via idDelta == 1.
    segments.add(_Segment(0xFFFF, 0xFFFF, 0x10000));

    final int segCount = segments.length;
    final int searchRange = 2 * _largestPowerOfTwo(segCount);
    final int entrySelector = _log2(_largestPowerOfTwo(segCount));
    final int rangeShift = 2 * segCount - searchRange;

    final ByteWriter writer = ByteWriter();
    final int length = 16 + segCount * 8;
    writer
      ..writeUint16(4) // format
      ..writeUint16(length)
      ..writeUint16(0) // language
      ..writeUint16(segCount * 2)
      ..writeUint16(searchRange)
      ..writeUint16(entrySelector)
      ..writeUint16(rangeShift);
    for (final _Segment segment in segments) {
      writer.writeUint16(segment.endCode);
    }
    writer.writeUint16(0); // reservedPad
    for (final _Segment segment in segments) {
      writer.writeUint16(segment.startCode);
    }
    for (final _Segment segment in segments) {
      writer.writeInt16(segment.idDelta);
    }
    for (final _ in segments) {
      writer.writeUint16(0); // idRangeOffset
    }
    return writer.toBytes();
  }

  static int _largestPowerOfTwo(int n) {
    int power = 1;
    while (power * 2 <= n) {
      power *= 2;
    }
    return power;
  }

  static int _log2(int n) {
    int result = 0;
    int value = n;
    while (value > 1) {
      value >>= 1;
      result++;
    }
    return result;
  }
}
