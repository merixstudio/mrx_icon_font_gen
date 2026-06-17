import 'dart:typed_data';

import 'package:mrx_icon_font_gen/src/font_generator/io/byte_writer.dart';

/// Builds the `hhea` (horizontal header) table.
class HheaTable {
  /// The OpenType tag for this table.
  String get tag => 'hhea';

  /// Typographic ascender, in font units.
  final int ascender;

  /// Typographic descender (negative), in font units.
  final int descender;

  /// Line gap, in font units.
  final int lineGap;

  /// The largest advance width of any glyph.
  final int advanceWidthMax;

  /// The smallest left side bearing of any glyph.
  final int minLeftSideBearing;

  /// The smallest right side bearing of any glyph.
  final int minRightSideBearing;

  /// The largest `xMax` extent of any glyph.
  final int xMaxExtent;

  /// The number of `longHorMetric` entries in the `hmtx` table.
  final int numberOfHMetrics;

  /// Creates an [HheaTable].
  HheaTable({
    required this.ascender,
    required this.descender,
    required this.lineGap,
    required this.advanceWidthMax,
    required this.minLeftSideBearing,
    required this.minRightSideBearing,
    required this.xMaxExtent,
    required this.numberOfHMetrics,
  });

  /// Returns the encoded `hhea` table bytes (36 bytes).
  Uint8List encode() {
    final ByteWriter writer = ByteWriter()
      ..writeFixed(1, 0) // version 1.0
      ..writeInt16(ascender)
      ..writeInt16(descender)
      ..writeInt16(lineGap)
      ..writeUint16(advanceWidthMax)
      ..writeInt16(minLeftSideBearing)
      ..writeInt16(minRightSideBearing)
      ..writeInt16(xMaxExtent)
      ..writeInt16(1) // caretSlopeRise
      ..writeInt16(0) // caretSlopeRun
      ..writeInt16(0) // caretOffset
      ..writeInt16(0) // reserved
      ..writeInt16(0) // reserved
      ..writeInt16(0) // reserved
      ..writeInt16(0) // reserved
      ..writeInt16(0) // metricDataFormat
      ..writeUint16(numberOfHMetrics);
    return writer.toBytes();
  }
}
