import 'dart:typed_data';

import 'package:mrx_icon_font_gen/src/font_generator/io/byte_writer.dart';
import 'package:mrx_icon_font_gen/src/font_generator/model/glyph.dart';
import 'package:mrx_icon_font_gen/src/font_generator/model/glyph_contour.dart';
import 'package:mrx_icon_font_gen/src/font_generator/model/glyph_point.dart';

// Simple glyph flag bits (OpenType `glyf` table).
const int _onCurve = 0x01;
const int _xShort = 0x02;
const int _yShort = 0x04;
const int _xSameOrPositive = 0x10;
const int _ySameOrPositive = 0x20;

/// Builds the `glyf` table and the matching `loca` offsets from a list of
/// glyph outlines.
///
/// Index `0` is expected to be the `.notdef` glyph (typically blank). Each
/// glyph is encoded as a simple (non-composite) TrueType glyph and padded to a
/// two-byte boundary so that the short `loca` format remains valid.
class GlyfTable {
  /// The OpenType tag for this table.
  String get tag => 'glyf';

  final List<GlyphOutline> _glyphs;
  late final Uint8List _bytes;
  late final List<int> _locations;
  int _maxPoints = 0;
  int _maxContours = 0;

  /// Builds the table for [glyphs] (index `0` is `.notdef`).
  GlyfTable(List<GlyphOutline> glyphs) : _glyphs = glyphs {
    _build();
  }

  /// The byte offsets of each glyph within the table, with a trailing entry for
  /// the total length. Has `glyphs.length + 1` elements.
  List<int> get locations => _locations;

  /// The largest point count of any single glyph.
  int get maxPoints => _maxPoints;

  /// The largest contour count of any single glyph.
  int get maxContours => _maxContours;

  /// Returns the encoded `glyf` table bytes.
  Uint8List encode() => _bytes;

  void _build() {
    final ByteWriter writer = ByteWriter();
    final List<int> locations = [0];
    for (final GlyphOutline glyph in _glyphs) {
      if (!glyph.isEmpty) {
        _writeGlyph(writer, glyph);
        // Pad each glyph to an even length so short `loca` offsets stay valid.
        if (writer.length % 2 != 0) {
          writer.writeUint8(0);
        }
        final int points = glyph.pointCount;
        if (points > _maxPoints) {
          _maxPoints = points;
        }
        if (glyph.contours.length > _maxContours) {
          _maxContours = glyph.contours.length;
        }
      }
      locations.add(writer.length);
    }
    _locations = locations;
    _bytes = writer.toBytes();
  }

  void _writeGlyph(ByteWriter writer, GlyphOutline glyph) {
    writer
      ..writeInt16(glyph.contours.length)
      ..writeInt16(glyph.xMin)
      ..writeInt16(glyph.yMin)
      ..writeInt16(glyph.xMax)
      ..writeInt16(glyph.yMax);

    int endIndex = -1;
    for (final GlyphContour contour in glyph.contours) {
      endIndex += contour.points.length;
      writer.writeUint16(endIndex);
    }
    // No instructions.
    writer.writeUint16(0);

    final List<GlyphPoint> points =
        glyph.contours.expand((GlyphContour c) => c.points).toList();

    final List<int> flags = [];
    final List<int> xData = [];
    final List<int> yData = [];
    int prevX = 0;
    int prevY = 0;
    for (final GlyphPoint point in points) {
      int flag = point.onCurve ? _onCurve : 0;
      final int dx = point.x - prevX;
      final int dy = point.y - prevY;
      prevX = point.x;
      prevY = point.y;

      if (dx == 0) {
        flag |= _xSameOrPositive;
      } else if (dx >= -255 && dx <= 255) {
        flag |= _xShort;
        if (dx > 0) {
          flag |= _xSameOrPositive;
        }
        xData.add(dx.abs());
      } else {
        xData
          ..add((dx >> 8) & 0xFF)
          ..add(dx & 0xFF);
      }

      if (dy == 0) {
        flag |= _ySameOrPositive;
      } else if (dy >= -255 && dy <= 255) {
        flag |= _yShort;
        if (dy > 0) {
          flag |= _ySameOrPositive;
        }
        yData.add(dy.abs());
      } else {
        yData
          ..add((dy >> 8) & 0xFF)
          ..add(dy & 0xFF);
      }
      flags.add(flag);
    }

    for (final int flag in flags) {
      writer.writeUint8(flag);
    }
    for (final int byte in xData) {
      writer.writeUint8(byte);
    }
    for (final int byte in yData) {
      writer.writeUint8(byte);
    }
  }
}
