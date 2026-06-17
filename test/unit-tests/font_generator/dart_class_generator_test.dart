import 'package:mrx_icon_font_gen/mrx_icon_font_gen.dart';
import 'package:test/test.dart';

void main() {
  group('DartClassGenerator', () {
    test('emits a private-constructor class named after the font', () {
      final String source = DartClassGenerator(
        className: 'ChessIcons',
        definitions: _definitions(),
      ).generate();
      expect(source, contains("import 'package:flutter/widgets.dart';"));
      expect(source, contains('class ChessIcons {'));
      expect(source, contains('ChessIcons._();'));
      expect(source, contains("static const _kFontFam = 'ChessIcons';"));
    });

    test('emits one IconData field per definition with lowercase hex codes',
        () {
      final String source = DartClassGenerator(
        className: 'ChessIcons',
        definitions: _definitions(),
      ).generate();
      expect(
        source,
        contains('static const IconData king = '
            'IconData(0xe800, fontFamily: _kFontFam);'),
      );
      expect(
        source,
        contains('static const IconData queen = '
            'IconData(0xe801, fontFamily: _kFontFam);'),
      );
    });

    test('credits offline generation rather than FlutterIcon', () {
      final String source = DartClassGenerator(
        className: 'ChessIcons',
        definitions: _definitions(),
      ).generate();
      expect(source, contains('generated offline by mrx_icon_font_gen'));
      expect(source, isNot(contains('fluttericon.com')));
    });
  });
}

List<GlyphDefinition> _definitions() => const [
      GlyphDefinition(
        uid: 'a',
        name: 'king',
        code: 0xE800,
        svgPath: [],
        width: 1000,
      ),
      GlyphDefinition(
        uid: 'b',
        name: 'queen',
        code: 0xE801,
        svgPath: [],
        width: 1000,
      ),
    ];
