import 'dart:typed_data';

import 'package:mrx_icon_font_gen/src/font_generator/io/byte_writer.dart';

/// Builds the `loca` table, which records the byte offset of every glyph within
/// the `glyf` table (plus a trailing offset equal to the total `glyf` length).
class LocaTable {
  /// The OpenType tag for this table.
  String get tag => 'loca';

  /// The glyph byte offsets, including the trailing total-length entry.
  final List<int> locations;

  /// The `head.indexToLocFormat` value: `0` for the short format (offsets/2 as
  /// uint16) or `1` for the long format (offsets as uint32).
  final int indexToLocFormat;

  /// Creates a [LocaTable].
  LocaTable({
    required this.locations,
    required this.indexToLocFormat,
  });

  /// Chooses the smallest valid `indexToLocFormat` for the given [locations].
  ///
  /// The short format can only be used when every offset is even and the
  /// largest offset fits in `uint16 * 2`.
  static int chooseFormat(List<int> locations) {
    final int last = locations.isEmpty ? 0 : locations.last;
    final bool allEven = locations.every((int o) => o.isEven);
    return (allEven && last <= 0x1FFFE) ? 0 : 1;
  }

  /// Returns the encoded `loca` table bytes.
  Uint8List encode() {
    final ByteWriter writer = ByteWriter();
    if (indexToLocFormat == 0) {
      for (final int offset in locations) {
        writer.writeUint16(offset ~/ 2);
      }
    } else {
      for (final int offset in locations) {
        writer.writeUint32(offset);
      }
    }
    return writer.toBytes();
  }
}
