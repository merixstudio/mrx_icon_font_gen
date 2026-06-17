import 'package:mrx_icon_font_gen/mrx_icon_font_gen.dart';
import 'package:petitparser/petitparser.dart';
import 'package:test/test.dart';

void main() {
  group('convert', () {
    test('an empty command list produces an empty outline', () {
      final GlyphOutline outline =
          const PathToGlyphConverter().convert([], advanceWidth: 0);
      expect(outline.isEmpty, isTrue);
      expect(outline.contours, isEmpty);
      expect(outline.advanceWidth, equals(0));
    });

    test('a closed square becomes one contour of four on-curve points', () {
      final GlyphOutline outline = const PathToGlyphConverter().convert(
        _parse('M100 100 L300 100 L300 300 L100 300 Z'),
        advanceWidth: 400,
      );
      expect(outline.advanceWidth, equals(400));
      expect(outline.contours.length, equals(1));
      final List<GlyphPoint> points = outline.contours.single.points;
      expect(points.every((GlyphPoint p) => p.onCurve), isTrue);
      // Y is flipped via y' = 850 - y.
      expect(
        points,
        equals(const [
          GlyphPoint(x: 100, y: 750, onCurve: true),
          GlyphPoint(x: 300, y: 750, onCurve: true),
          GlyphPoint(x: 300, y: 550, onCurve: true),
          GlyphPoint(x: 100, y: 550, onCurve: true),
        ]),
      );
    });

    test('a quadratic curve yields an off-curve control between on-curve ends',
        () {
      final GlyphOutline outline = const PathToGlyphConverter().convert(
        _parse('M0 0 Q50 100 100 0'),
        advanceWidth: 100,
      );
      final List<GlyphPoint> points = outline.contours.single.points;
      expect(
        points,
        equals(const [
          GlyphPoint(x: 0, y: 850, onCurve: true),
          GlyphPoint(x: 50, y: 750, onCurve: false),
          GlyphPoint(x: 100, y: 850, onCurve: true),
        ]),
      );
    });

    test('a cubic that is a degree-elevated quadratic becomes one quadratic',
        () {
      // Quadratic control (50,100) elevated to a cubic.
      final GlyphOutline outline = const PathToGlyphConverter().convert(
        _parse('M0 0 C33.33 66.67 66.67 66.67 100 0'),
        advanceWidth: 100,
      );
      final List<GlyphPoint> points = outline.contours.single.points;
      expect(points.length, equals(3));
      expect(points[0], equals(const GlyphPoint(x: 0, y: 850, onCurve: true)));
      expect(points[1].onCurve, isFalse);
      expect((points[1].x - 50).abs() <= 1, isTrue);
      expect((points[1].y - 750).abs() <= 1, isTrue);
      expect(
        points[2],
        equals(const GlyphPoint(x: 100, y: 850, onCurve: true)),
      );
    });

    test('relative commands resolve to the same outline as absolute', () {
      final GlyphOutline absolute = const PathToGlyphConverter().convert(
        _parse('M100 100 L300 100 L300 300 L100 300 Z'),
        advanceWidth: 400,
      );
      final GlyphOutline relative = const PathToGlyphConverter().convert(
        _parse('m100 100 l200 0 l0 200 l-200 0 z'),
        advanceWidth: 400,
      );
      expect(relative, equals(absolute));
    });

    test('a relative cubic resolves to the same outline as its absolute form',
        () {
      final GlyphOutline absolute = const PathToGlyphConverter().convert(
        _parse('M0 0 C0 100 100 100 100 0'),
        advanceWidth: 100,
      );
      final GlyphOutline relative = const PathToGlyphConverter().convert(
        _parse('m0 0 c0 100 100 100 100 0'),
        advanceWidth: 100,
      );
      expect(relative, equals(absolute));
    });

    test('multiple moveto commands produce multiple contours', () {
      final GlyphOutline outline = const PathToGlyphConverter().convert(
        _parse('M0 0 L10 0 L10 10 Z M20 20 L30 20 L30 30 Z'),
        advanceWidth: 40,
      );
      expect(outline.contours.length, equals(2));
    });

    test('the Y flip honours a custom ascent', () {
      final GlyphOutline outline = const PathToGlyphConverter(ascent: 1000)
          .convert(_parse('M0 0 L100 200 Z'), advanceWidth: 100);
      expect(
        outline.contours.single.points,
        equals(const [
          GlyphPoint(x: 0, y: 1000, onCurve: true),
          GlyphPoint(x: 100, y: 800, onCurve: true),
        ]),
      );
    });
  });
}

final Parser _pathParser = PathGrammarDefinition().build();

List<Command> _parse(String d) => _pathParser.parse(d).value as List<Command>;
