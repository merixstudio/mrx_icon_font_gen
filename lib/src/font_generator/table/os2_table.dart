import 'dart:typed_data';

import 'package:mrx_icon_font_gen/src/font_generator/io/byte_writer.dart';

/// Builds the `OS/2` table (version 1, 86 bytes).
class Os2Table {
  /// The OpenType tag for this table.
  String get tag => 'OS/2';

  /// Average glyph advance width.
  final int xAvgCharWidth;

  /// The lowest mapped code point.
  final int firstCharIndex;

  /// The highest mapped code point.
  final int lastCharIndex;

  /// Typographic ascender.
  final int typoAscender;

  /// Typographic descender (negative).
  final int typoDescender;

  /// Windows ascent (positive).
  final int winAscent;

  /// Windows descent (positive).
  final int winDescent;

  /// Creates an [Os2Table].
  Os2Table({
    required this.xAvgCharWidth,
    required this.firstCharIndex,
    required this.lastCharIndex,
    required this.typoAscender,
    required this.typoDescender,
    required this.winAscent,
    required this.winDescent,
  });

  /// Returns the encoded `OS/2` table bytes (86 bytes).
  Uint8List encode() {
    final ByteWriter writer = ByteWriter()
      ..writeUint16(1) // version
      ..writeInt16(xAvgCharWidth)
      ..writeUint16(400) // usWeightClass: Normal
      ..writeUint16(5) // usWidthClass: Medium
      ..writeUint16(0) // fsType: installable
      ..writeInt16(650) // ySubscriptXSize
      ..writeInt16(700) // ySubscriptYSize
      ..writeInt16(0) // ySubscriptXOffset
      ..writeInt16(140) // ySubscriptYOffset
      ..writeInt16(650) // ySuperscriptXSize
      ..writeInt16(700) // ySuperscriptYSize
      ..writeInt16(0) // ySuperscriptXOffset
      ..writeInt16(480) // ySuperscriptYOffset
      ..writeInt16(50) // yStrikeoutSize
      ..writeInt16(258) // yStrikeoutPosition
      ..writeInt16(0); // sFamilyClass
    for (int i = 0; i < 10; i++) {
      writer.writeUint8(0); // panose
    }
    writer
      ..writeUint32(0) // ulUnicodeRange1
      ..writeUint32(1 << 28) // ulUnicodeRange2: Private Use Area (bit 60)
      ..writeUint32(0) // ulUnicodeRange3
      ..writeUint32(0) // ulUnicodeRange4
      ..writeTag('MRX ') // achVendID
      ..writeUint16(0x0040) // fsSelection: REGULAR
      ..writeUint16(firstCharIndex)
      ..writeUint16(lastCharIndex)
      ..writeInt16(typoAscender)
      ..writeInt16(typoDescender)
      ..writeInt16(0) // sTypoLineGap
      ..writeUint16(winAscent)
      ..writeUint16(winDescent)
      ..writeUint32(1) // ulCodePageRange1: Latin 1
      ..writeUint32(0); // ulCodePageRange2
    return writer.toBytes();
  }
}
