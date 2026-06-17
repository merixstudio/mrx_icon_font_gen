import 'dart:typed_data';

import 'package:mrx_icon_font_gen/src/font_generator/io/byte_writer.dart';
import 'package:mrx_icon_font_gen/src/font_generator/model/glyph.dart';

/// Builds the `hmtx` (horizontal metrics) table.
///
/// Every glyph is given a full `longHorMetric` entry (advance width + left side
/// bearing), so `numberOfHMetrics` equals the glyph count.
class HmtxTable {
  /// The OpenType tag for this table.
  String get tag => 'hmtx';

  /// The glyphs, in glyph-id order (index `0` is `.notdef`).
  final List<GlyphOutline> glyphs;

  /// Creates an [HmtxTable].
  HmtxTable({
    required this.glyphs,
  });

  /// The number of `longHorMetric` entries (equal to the glyph count).
  int get numberOfHMetrics => glyphs.length;

  /// Returns the encoded `hmtx` table bytes.
  Uint8List encode() {
    final ByteWriter writer = ByteWriter();
    for (final GlyphOutline glyph in glyphs) {
      writer
        ..writeUint16(glyph.advanceWidth)
        ..writeInt16(glyph.isEmpty ? 0 : glyph.xMin);
    }
    return writer.toBytes();
  }
}
