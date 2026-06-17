import 'dart:typed_data';

import 'package:mrx_icon_font_gen/mrx_icon_font_gen.dart';
import 'package:test/test.dart';

void main() {
  group('GlyfTable', () {
    test('an empty .notdef contributes no bytes and equal loca offsets', () {
      final GlyfTable glyf = GlyfTable([_empty()]);
      expect(glyf.encode().length, equals(0));
      expect(glyf.locations, equals([0, 0]));
    });

    test('encodes a square glyph that round-trips through a decoder', () {
      final GlyfTable glyf = GlyfTable([_empty(), _square()]);
      // locations: [notdef=0, square start=0, end]
      expect(glyf.locations.length, equals(3));
      expect(glyf.locations[0], equals(0));
      expect(glyf.locations[1], equals(0));

      final Uint8List bytes = glyf.encode();
      final ByteData data = ByteData.sublistView(bytes);
      expect(data.getInt16(0), equals(1)); // numberOfContours
      expect(data.getInt16(2), equals(100)); // xMin
      expect(data.getInt16(4), equals(550)); // yMin
      expect(data.getInt16(6), equals(300)); // xMax
      expect(data.getInt16(8), equals(750)); // yMax
      expect(glyf.maxContours, equals(1));
      expect(glyf.maxPoints, equals(4));
    });
  });

  group('LocaTable', () {
    test('chooses the short format for small even offsets', () {
      expect(LocaTable.chooseFormat([0, 0, 24, 48]), equals(0));
    });

    test('chooses the long format for odd offsets', () {
      expect(LocaTable.chooseFormat([0, 3]), equals(1));
    });

    test('short format stores offsets divided by two', () {
      final Uint8List bytes = LocaTable(
        locations: [0, 0, 24],
        indexToLocFormat: 0,
      ).encode();
      final ByteData data = ByteData.sublistView(bytes);
      expect(data.getUint16(0), equals(0));
      expect(data.getUint16(2), equals(0));
      expect(data.getUint16(4), equals(12));
    });
  });
}

GlyphOutline _empty() => const GlyphOutline(contours: [], advanceWidth: 0);

GlyphOutline _square() {
  // A square with Y already flipped (x in [100,300], y in [550,750]).
  return const GlyphOutline(
    advanceWidth: 400,
    contours: [
      GlyphContour(
        points: [
          GlyphPoint(x: 100, y: 750, onCurve: true),
          GlyphPoint(x: 300, y: 750, onCurve: true),
          GlyphPoint(x: 300, y: 550, onCurve: true),
          GlyphPoint(x: 100, y: 550, onCurve: true),
        ],
      ),
    ],
  );
}
