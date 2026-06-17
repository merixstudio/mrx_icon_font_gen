import 'dart:typed_data';

import 'package:mrx_icon_font_gen/src/font_generator/io/byte_writer.dart';

/// Builds the `maxp` (maximum profile) table, version 1.0.
class MaxpTable {
  /// The OpenType tag for this table.
  String get tag => 'maxp';

  /// The number of glyphs in the font.
  final int numGlyphs;

  /// The largest point count of any single (non-composite) glyph.
  final int maxPoints;

  /// The largest contour count of any single (non-composite) glyph.
  final int maxContours;

  /// Creates a [MaxpTable].
  MaxpTable({
    required this.numGlyphs,
    required this.maxPoints,
    required this.maxContours,
  });

  /// Returns the encoded `maxp` table bytes (32 bytes).
  Uint8List encode() {
    final ByteWriter writer = ByteWriter()
      ..writeFixed(1, 0) // version 1.0
      ..writeUint16(numGlyphs)
      ..writeUint16(maxPoints)
      ..writeUint16(maxContours)
      ..writeUint16(0) // maxCompositePoints
      ..writeUint16(0) // maxCompositeContours
      ..writeUint16(1) // maxZones
      ..writeUint16(0) // maxTwilightPoints
      ..writeUint16(0) // maxStorage
      ..writeUint16(0) // maxFunctionDefs
      ..writeUint16(0) // maxInstructionDefs
      ..writeUint16(0) // maxStackElements
      ..writeUint16(0) // maxSizeOfInstructions
      ..writeUint16(0) // maxComponentElements
      ..writeUint16(0); // maxComponentDepth
    return writer.toBytes();
  }
}
