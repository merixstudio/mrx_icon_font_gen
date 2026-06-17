import 'dart:typed_data';

import 'package:mrx_icon_font_gen/src/font_generator/io/byte_writer.dart';

/// Builds the `post` table using version 3.0, which carries no per-glyph names.
class PostTable {
  /// The OpenType tag for this table.
  String get tag => 'post';

  /// Creates a [PostTable].
  const PostTable();

  /// Returns the encoded `post` table bytes (32 bytes).
  Uint8List encode() {
    final ByteWriter writer = ByteWriter()
      ..writeFixed(3, 0) // version 3.0
      ..writeFixed(0, 0) // italicAngle
      ..writeInt16(0) // underlinePosition
      ..writeInt16(0) // underlineThickness
      ..writeUint32(0) // isFixedPitch
      ..writeUint32(0) // minMemType42
      ..writeUint32(0) // maxMemType42
      ..writeUint32(0) // minMemType1
      ..writeUint32(0); // maxMemType1
    return writer.toBytes();
  }
}
