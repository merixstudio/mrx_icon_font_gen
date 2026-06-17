import 'dart:typed_data';

import 'package:mrx_icon_font_gen/src/font_generator/io/byte_writer.dart';
import 'package:mrx_icon_font_gen/src/font_generator/model/font_glyph.dart';
import 'package:mrx_icon_font_gen/src/font_generator/model/glyph.dart';
import 'package:mrx_icon_font_gen/src/font_generator/table/cmap_table.dart';
import 'package:mrx_icon_font_gen/src/font_generator/table/glyf_table.dart';
import 'package:mrx_icon_font_gen/src/font_generator/table/head_table.dart';
import 'package:mrx_icon_font_gen/src/font_generator/table/hhea_table.dart';
import 'package:mrx_icon_font_gen/src/font_generator/table/hmtx_table.dart';
import 'package:mrx_icon_font_gen/src/font_generator/table/loca_table.dart';
import 'package:mrx_icon_font_gen/src/font_generator/table/maxp_table.dart';
import 'package:mrx_icon_font_gen/src/font_generator/table/name_table.dart';
import 'package:mrx_icon_font_gen/src/font_generator/table/os2_table.dart';
import 'package:mrx_icon_font_gen/src/font_generator/table/post_table.dart';

/// A finished table ready to be placed into the font file.
class _Table {
  _Table(this.tag, this.bytes);

  final String tag;
  final Uint8List bytes;
}

/// Assembles a complete, offline-generated TrueType font from a list of
/// [FontGlyph]s.
///
/// The font uses 1000 units per em with an ascent of 850 and descent of -150,
/// matching the metrics the FlutterIcon/fontello pipeline produced. Glyph id 0
/// is a blank `.notdef`; the supplied glyphs are assigned ids `1..n` in order.
class TtfFontBuilder {
  /// Units per em for the generated font.
  static const int unitsPerEm = 1000;

  /// Font ascent, in font units.
  static const int ascent = 850;

  /// Font descent (negative), in font units.
  static const int descent = -150;

  /// Magic constant used when computing `head.checkSumAdjustment`.
  static const int _checkSumMagic = 0xB1B0AFBA;

  /// The font family name (also used to derive the PostScript name).
  final String familyName;

  /// The icon glyphs, in glyph-id order (the first becomes glyph id 1).
  final List<FontGlyph> glyphs;

  /// Creates a [TtfFontBuilder].
  TtfFontBuilder({
    required this.familyName,
    required this.glyphs,
  });

  /// Builds the font and returns its complete byte stream.
  Uint8List build() {
    // Glyph id 0 is a blank `.notdef`.
    final List<GlyphOutline> outlines = [
      const GlyphOutline(contours: [], advanceWidth: 0),
      ...glyphs.map((FontGlyph g) => g.outline),
    ];

    final GlyfTable glyf = GlyfTable(outlines);
    final int locFormat = LocaTable.chooseFormat(glyf.locations);
    final LocaTable loca = LocaTable(
      locations: glyf.locations,
      indexToLocFormat: locFormat,
    );

    final Iterable<GlyphOutline> drawn =
        outlines.where((GlyphOutline o) => !o.isEmpty);
    final int fontXMin = _reduce(drawn.map((o) => o.xMin), 0, _min);
    final int fontYMin = _reduce(drawn.map((o) => o.yMin), 0, _min);
    final int fontXMax = _reduce(drawn.map((o) => o.xMax), 0, _max);
    final int fontYMax = _reduce(drawn.map((o) => o.yMax), 0, _max);

    final int advanceWidthMax =
        _reduce(outlines.map((o) => o.advanceWidth), 0, _max);
    final int minLeftSideBearing = _reduce(drawn.map((o) => o.xMin), 0, _min);
    final int minRightSideBearing =
        _reduce(drawn.map((o) => o.advanceWidth - o.xMax), 0, _min);
    final int xMaxExtent = _reduce(drawn.map((o) => o.xMax), 0, _max);

    final Map<int, int> cmapEntries = {
      for (int i = 0; i < glyphs.length; i++) glyphs[i].codePoint: i + 1,
    };
    final List<int> codePoints = glyphs.map((g) => g.codePoint).toList();
    final int firstChar = codePoints.isEmpty ? 0 : _reduce(codePoints, 0, _min);
    final int lastChar = codePoints.isEmpty ? 0 : _reduce(codePoints, 0, _max);
    final int avgWidth = glyphs.isEmpty
        ? 0
        : (glyphs
                    .map((g) => g.outline.advanceWidth)
                    .fold<int>(0, (int a, int b) => a + b) /
                glyphs.length)
            .round();

    final HeadTable head = HeadTable(
      unitsPerEm: unitsPerEm,
      xMin: fontXMin,
      yMin: fontYMin,
      xMax: fontXMax,
      yMax: fontYMax,
      indexToLocFormat: locFormat,
    );

    final List<_Table> tables = [
      _Table('OS/2', _os2(avgWidth, firstChar, lastChar).encode()),
      _Table(
        'cmap',
        CmapTable(codePointToGlyphId: cmapEntries).encode(),
      ),
      _Table('glyf', glyf.encode()),
      _Table('head', head.encode()),
      _Table(
        'hhea',
        HheaTable(
          ascender: ascent,
          descender: descent,
          lineGap: 0,
          advanceWidthMax: advanceWidthMax,
          minLeftSideBearing: minLeftSideBearing,
          minRightSideBearing: minRightSideBearing,
          xMaxExtent: xMaxExtent,
          numberOfHMetrics: outlines.length,
        ).encode(),
      ),
      _Table('hmtx', HmtxTable(glyphs: outlines).encode()),
      _Table('loca', loca.encode()),
      _Table(
        'maxp',
        MaxpTable(
          numGlyphs: outlines.length,
          maxPoints: glyf.maxPoints,
          maxContours: glyf.maxContours,
        ).encode(),
      ),
      _Table('name', NameTable(familyName: familyName).encode()),
      _Table('post', const PostTable().encode()),
    ]..sort((a, b) => a.tag.compareTo(b.tag));

    return _assemble(tables);
  }

  Os2Table _os2(int avgWidth, int firstChar, int lastChar) => Os2Table(
        xAvgCharWidth: avgWidth,
        firstCharIndex: firstChar,
        lastCharIndex: lastChar,
        typoAscender: ascent,
        typoDescender: descent,
        winAscent: ascent,
        winDescent: -descent,
      );

  Uint8List _assemble(List<_Table> tables) {
    final int numTables = tables.length;
    final int headerSize = 12 + numTables * 16;

    // Lay out table bodies (each padded to a 4-byte boundary).
    int offset = headerSize;
    final List<int> offsets = [];
    final List<int> paddedLengths = [];
    for (final _Table table in tables) {
      offsets.add(offset);
      final int padded = _roundUp4(table.bytes.length);
      paddedLengths.add(padded);
      offset += padded;
    }
    final int totalSize = offset;

    final int searchRange = 16 * _largestPowerOfTwo(numTables);
    final int entrySelector = _log2(_largestPowerOfTwo(numTables));
    final int rangeShift = numTables * 16 - searchRange;

    final ByteWriter writer = ByteWriter()
      ..writeUint32(0x00010000) // sfntVersion
      ..writeUint16(numTables)
      ..writeUint16(searchRange)
      ..writeUint16(entrySelector)
      ..writeUint16(rangeShift);

    int headOffset = 0;
    for (int i = 0; i < numTables; i++) {
      final _Table table = tables[i];
      if (table.tag == 'head') {
        headOffset = offsets[i];
      }
      writer
        ..writeTag(table.tag)
        ..writeUint32(ByteWriter.tableChecksum(table.bytes))
        ..writeUint32(offsets[i])
        ..writeUint32(table.bytes.length);
    }

    for (int i = 0; i < numTables; i++) {
      writer.writeBytes(tables[i].bytes);
      for (int p = tables[i].bytes.length; p < paddedLengths[i]; p++) {
        writer.writeUint8(0);
      }
    }

    final Uint8List font = writer.toBytes();
    assert(font.length == totalSize);

    // Patch head.checkSumAdjustment.
    final int checksum = ByteWriter.tableChecksum(font);
    final int adjustment = (_checkSumMagic - checksum) & 0xFFFFFFFF;
    final int patchAt = headOffset + HeadTable.checkSumAdjustmentOffset;
    font[patchAt] = (adjustment >> 24) & 0xFF;
    font[patchAt + 1] = (adjustment >> 16) & 0xFF;
    font[patchAt + 2] = (adjustment >> 8) & 0xFF;
    font[patchAt + 3] = adjustment & 0xFF;

    return font;
  }

  static int _roundUp4(int n) => (n + 3) & ~3;

  static int _min(int a, int b) => a < b ? a : b;

  static int _max(int a, int b) => a > b ? a : b;

  static int _reduce(
    Iterable<int> values,
    int fallback,
    int Function(int, int) op,
  ) {
    if (values.isEmpty) {
      return fallback;
    }
    return values.reduce(op);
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
