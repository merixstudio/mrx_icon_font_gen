import 'dart:typed_data';

import 'package:mrx_icon_font_gen/mrx_icon_font_gen.dart';
import 'package:petitparser/petitparser.dart';
import 'package:test/test.dart';

void main() {
  group('TtfFontBuilder', () {
    late Uint8List font;

    setUp(() {
      font = TtfFontBuilder(
        familyName: 'TestIcons',
        glyphs: [
          FontGlyph(
            name: 'square',
            codePoint: 0xE800,
            outline: const PathToGlyphConverter().convert(
              _parse('M100 100 L300 100 L300 300 L100 300 Z'),
              advanceWidth: 400,
            ),
          ),
        ],
      ).build();
    });

    test('starts with the TrueType sfnt version', () {
      final ByteData data = ByteData.sublistView(font);
      expect(data.getUint32(0), equals(0x00010000));
    });

    test('emits ten tables whose directory is sorted by tag', () {
      final _Sfnt sfnt = _Sfnt(font);
      expect(sfnt.tables.length, equals(10));
      final List<String> tags = sfnt.tables.keys.toList();
      final List<String> sorted = [...tags]..sort();
      expect(tags, equals(sorted));
      expect(
        tags,
        containsAll(<String>[
          'OS/2',
          'cmap',
          'glyf',
          'head',
          'hhea',
          'hmtx',
          'loca',
          'maxp',
          'name',
          'post',
        ]),
      );
    });

    test('every directory entry points to real bytes', () {
      final _Sfnt sfnt = _Sfnt(font);
      for (final _TableRecord record in sfnt.tables.values) {
        expect(record.offset + record.length, lessThanOrEqualTo(font.length));
      }
    });

    test('head carries the expected metrics and a valid checkSumAdjustment',
        () {
      final _Sfnt sfnt = _Sfnt(font);
      final _TableRecord head = sfnt.tables['head']!;
      final ByteData data = ByteData.sublistView(font);
      expect(data.getUint16(head.offset + 18), equals(1000)); // unitsPerEm
      expect(data.getUint32(head.offset + 12), equals(0x5F0F3CF5)); // magic
      // The whole-font checksum must equal the magic constant after patching.
      expect(ByteWriter.tableChecksum(font), equals(0xB1B0AFBA));
    });

    test('maxp, hmtx and loca agree on the glyph count', () {
      final _Sfnt sfnt = _Sfnt(font);
      final ByteData data = ByteData.sublistView(font);
      final int numGlyphs = data.getUint16(sfnt.tables['maxp']!.offset + 4);
      expect(numGlyphs, equals(2)); // .notdef + 1 icon
      // hmtx has numGlyphs * 4 bytes (a full metric per glyph).
      expect(sfnt.tables['hmtx']!.length, equals(numGlyphs * 4));
    });

    test('glyph 1 has the expected Y-flipped bounding box', () {
      final _Sfnt sfnt = _Sfnt(font);
      final ByteData data = ByteData.sublistView(font);
      final int headOffset = sfnt.tables['head']!.offset;
      final int locFormat = data.getInt16(headOffset + 50);
      final int locaOffset = sfnt.tables['loca']!.offset;
      final int glyfOffset = sfnt.tables['glyf']!.offset;

      int locaAt(int i) => locFormat == 0
          ? data.getUint16(locaOffset + i * 2) * 2
          : data.getUint32(locaOffset + i * 4);

      final int start = locaAt(1);
      final int end = locaAt(2);
      expect(end, greaterThan(start));
      final int g = glyfOffset + start;
      expect(data.getInt16(g), equals(1)); // numberOfContours
      expect(data.getInt16(g + 2), equals(100)); // xMin
      expect(data.getInt16(g + 4), equals(550)); // yMin
      expect(data.getInt16(g + 6), equals(300)); // xMax
      expect(data.getInt16(g + 8), equals(750)); // yMax
    });

    test('cmap maps 0xE800 to glyph id 1', () {
      final _Sfnt sfnt = _Sfnt(font);
      expect(sfnt.lookupGlyph(0xE800), equals(1));
      expect(sfnt.lookupGlyph(0xE801), equals(0)); // unmapped
    });
  });
}

final Parser _pathParser = PathGrammarDefinition().build();

List<Command> _parse(String d) => _pathParser.parse(d).value as List<Command>;

class _TableRecord {
  _TableRecord(this.offset, this.length);

  final int offset;
  final int length;
}

/// A minimal sfnt reader used to validate the builder's output.
class _Sfnt {
  _Sfnt(this.bytes) : _data = ByteData.sublistView(bytes) {
    final int numTables = _data.getUint16(4);
    for (int i = 0; i < numTables; i++) {
      final int recordOffset = 12 + i * 16;
      final String tag = String.fromCharCodes(
        bytes.sublist(recordOffset, recordOffset + 4),
      );
      final int offset = _data.getUint32(recordOffset + 8);
      final int length = _data.getUint32(recordOffset + 12);
      tables[tag] = _TableRecord(offset, length);
    }
  }

  final Uint8List bytes;
  final ByteData _data;
  final Map<String, _TableRecord> tables = {};

  /// Resolves [codePoint] through the first format-4 cmap subtable.
  int lookupGlyph(int codePoint) {
    final int cmapOffset = tables['cmap']!.offset;
    // Resolve the first encoding record's subtable.
    final int subOffset = cmapOffset + _data.getUint32(cmapOffset + 4 + 4);
    expect(_data.getUint16(subOffset), equals(4)); // format
    final int segX2 = _data.getUint16(subOffset + 6);
    final int segCount = segX2 ~/ 2;
    final int endCodes = subOffset + 14;
    final int startCodes = endCodes + segX2 + 2;
    final int idDeltas = startCodes + segX2;
    final int idRangeOffsets = idDeltas + segX2;
    for (int s = 0; s < segCount; s++) {
      final int end = _data.getUint16(endCodes + s * 2);
      final int start = _data.getUint16(startCodes + s * 2);
      if (codePoint < start || codePoint > end) {
        continue;
      }
      final int rangeOffset = _data.getUint16(idRangeOffsets + s * 2);
      if (rangeOffset != 0) {
        return 0; // not used by this builder
      }
      final int delta = _data.getInt16(idDeltas + s * 2);
      return (codePoint + delta) & 0xFFFF;
    }
    return 0;
  }
}
