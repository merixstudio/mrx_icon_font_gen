import 'dart:typed_data';

import 'package:mrx_icon_font_gen/src/font_generator/io/byte_writer.dart';

/// Builds the `head` (font header) table.
///
/// The `checkSumAdjustment` field is written as `0`; the font assembler patches
/// it in the final byte stream once the whole-font checksum is known. The
/// `checkSumAdjustment` lives at byte offset [checkSumAdjustmentOffset] within
/// the encoded table.
class HeadTable {
  /// The OpenType tag for this table.
  String get tag => 'head';

  /// The byte offset of the `checkSumAdjustment` field within the table.
  static const int checkSumAdjustmentOffset = 8;

  /// The magic number every `head` table must contain.
  static const int magicNumber = 0x5F0F3CF5;

  /// Font units per em.
  final int unitsPerEm;

  /// Minimum X across all glyphs.
  final int xMin;

  /// Minimum Y across all glyphs.
  final int yMin;

  /// Maximum X across all glyphs.
  final int xMax;

  /// Maximum Y across all glyphs.
  final int yMax;

  /// `0` for short `loca` offsets, `1` for long.
  final int indexToLocFormat;

  /// Creates a [HeadTable].
  HeadTable({
    required this.unitsPerEm,
    required this.xMin,
    required this.yMin,
    required this.xMax,
    required this.yMax,
    required this.indexToLocFormat,
  });

  /// Returns the encoded `head` table bytes (54 bytes).
  Uint8List encode() {
    final ByteWriter writer = ByteWriter()
      ..writeFixed(1, 0) // version 1.0
      ..writeFixed(1, 0) // fontRevision 1.0
      ..writeUint32(0) // checkSumAdjustment (patched later)
      ..writeUint32(magicNumber)
      ..writeUint16(0x000B) // flags
      ..writeUint16(unitsPerEm)
      ..writeLongDateTime(0) // created
      ..writeLongDateTime(0) // modified
      ..writeInt16(xMin)
      ..writeInt16(yMin)
      ..writeInt16(xMax)
      ..writeInt16(yMax)
      ..writeUint16(0) // macStyle
      ..writeUint16(8) // lowestRecPPEM
      ..writeInt16(2) // fontDirectionHint
      ..writeInt16(indexToLocFormat)
      ..writeInt16(0); // glyphDataFormat
    return writer.toBytes();
  }
}
