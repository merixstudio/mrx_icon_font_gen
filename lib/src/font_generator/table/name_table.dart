import 'dart:typed_data';

import 'package:mrx_icon_font_gen/src/font_generator/io/byte_writer.dart';

/// A single name record value, identified by its OpenType `nameID`.
class _NameValue {
  _NameValue(this.nameId, this.value);

  final int nameId;
  final String value;
}

/// Builds the `name` table.
///
/// Emits the core Windows (platform 3, encoding 1, language 0x409) name records
/// — family, subfamily, unique id, full name, version and PostScript name — as
/// UTF-16BE strings.
class NameTable {
  /// The OpenType tag for this table.
  String get tag => 'name';

  /// The font family name.
  final String familyName;

  /// Creates a [NameTable].
  NameTable({
    required this.familyName,
  });

  /// Returns the encoded `name` table bytes.
  Uint8List encode() {
    final String postScriptName = _toPostScriptName(familyName);
    final List<_NameValue> values = [
      _NameValue(1, familyName),
      _NameValue(2, 'Regular'),
      _NameValue(3, '$familyName Regular'),
      _NameValue(4, familyName),
      _NameValue(5, 'Version 1.0'),
      _NameValue(6, postScriptName),
    ];

    final ByteWriter strings = ByteWriter();
    final List<List<int>> offsetsAndLengths = [];
    for (final _NameValue value in values) {
      final int offset = strings.length;
      final List<int> encoded = _utf16be(value.value);
      strings.writeBytes(encoded);
      offsetsAndLengths.add([offset, encoded.length]);
    }

    final int stringOffset = 6 + values.length * 12;
    final ByteWriter writer = ByteWriter()
      ..writeUint16(0) // format
      ..writeUint16(values.length)
      ..writeUint16(stringOffset);
    for (int i = 0; i < values.length; i++) {
      writer
        ..writeUint16(3) // platformID: Windows
        ..writeUint16(1) // encodingID: Unicode BMP
        ..writeUint16(0x0409) // languageID: en-US
        ..writeUint16(values[i].nameId)
        ..writeUint16(offsetsAndLengths[i][1]) // length
        ..writeUint16(offsetsAndLengths[i][0]); // offset
    }
    writer.writeBytes(strings.toBytes());
    return writer.toBytes();
  }

  static List<int> _utf16be(String value) {
    final List<int> bytes = [];
    for (final int unit in value.codeUnits) {
      bytes
        ..add((unit >> 8) & 0xFF)
        ..add(unit & 0xFF);
    }
    return bytes;
  }

  /// Produces a PostScript-safe name (no spaces or disallowed characters).
  static String _toPostScriptName(String name) {
    final String filtered = name.replaceAll(RegExp('[^A-Za-z0-9]'), '');
    return filtered.isEmpty ? 'IconFont' : filtered;
  }
}
