import 'dart:io';

import 'package:mrx_icon_font_gen/src/config_generator/config_generator.dart';
import 'package:mrx_icon_font_gen/src/config_generator/model/generator_options.dart';
import 'package:mrx_icon_font_gen/src/config_generator/model/glyph_definition.dart';
import 'package:mrx_icon_font_gen/src/config_generator/model/icon_file.dart';
import 'package:test/test.dart';

void main() {
  group('buildDefinitions code-point assignment', () {
    late Directory tempDir;

    setUp(() {
      tempDir = Directory.systemTemp.createTempSync('config_gen_test');
    });

    tearDown(() {
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    });

    test('assigns sequential code points from 0xE800 on the first run', () {
      _writeSvg(tempDir, 'apple.svg', 'M0 0 L10 0 L10 10 Z');
      _writeSvg(tempDir, 'mango.svg', 'M0 0 L20 0 L20 20 Z');

      final Map<String, int> codes = _codesByName(_build(tempDir));
      expect(codes['apple'], equals(0xE800));
      expect(codes['mango'], equals(0xE801));
    });

    test('reuses persisted code points and keeps existing icons stable', () {
      _writeSvg(tempDir, 'apple.svg', 'M0 0 L10 0 L10 10 Z');
      _writeSvg(tempDir, 'mango.svg', 'M0 0 L20 0 L20 20 Z');

      // First run persists the mapping into config.json.
      final ConfigGenerator first = _generator(tempDir);
      final List<GlyphDefinition> firstDefs = first.buildDefinitions();
      first.generate(firstDefs);
      final Map<String, int> firstCodes = _codesByName(firstDefs);

      // Add an icon that sorts alphabetically first.
      _writeSvg(tempDir, 'aardvark.svg', 'M0 0 L30 0 L30 30 Z');

      final Map<String, int> secondCodes = _codesByName(_build(tempDir));

      // Existing icons keep their original code points despite the new icon
      // sorting ahead of them.
      expect(secondCodes['apple'], equals(firstCodes['apple']));
      expect(secondCodes['mango'], equals(firstCodes['mango']));
      // The new icon gets the next free code point, not 0xE800.
      expect(secondCodes['aardvark'], equals(0xE802));
    });

    test("reuses a removed icon's freed code point for a new icon", () {
      _writeSvg(tempDir, 'apple.svg', 'M0 0 L10 0 L10 10 Z');
      _writeSvg(tempDir, 'mango.svg', 'M0 0 L20 0 L20 20 Z');
      // persist: apple=0xE800, mango=0xE801
      final ConfigGenerator initial = _generator(tempDir);
      initial.generate(initial.buildDefinitions());

      // Remove apple, add a brand-new icon.
      File('${tempDir.path}/apple.svg').deleteSync();
      _writeSvg(tempDir, 'pear.svg', 'M0 0 L40 0 L40 40 Z');

      final Map<String, int> codes = _codesByName(_build(tempDir));
      expect(codes['mango'], equals(0xE801)); // unchanged
      expect(codes['pear'], equals(0xE800)); // fills the freed slot
      expect(codes.containsKey('apple'), isFalse);
    });
  });
}

List<GlyphDefinition> _build(Directory dir) =>
    _generator(dir).buildDefinitions();

ConfigGenerator _generator(Directory dir) {
  final List<File> svgs = dir
      .listSync()
      .whereType<File>()
      .where((File f) => f.path.endsWith('.svg'))
      .toList()
    ..sort((File a, File b) => a.path.compareTo(b.path));
  final List<IconFile> iconFiles = [
    for (final File file in svgs) IconFile(file: file)..parse(),
  ];
  return ConfigGenerator(
    options: GeneratorOptions(
      from: dir.path,
      outConfig: dir.path,
      outFont: dir.path,
      outFlutter: dir.path,
      className: 'TestIcons',
    ),
    files: iconFiles,
  );
}

Map<String, int> _codesByName(List<GlyphDefinition> definitions) => {
      for (final GlyphDefinition d in definitions) d.name: d.code,
    };

void _writeSvg(Directory dir, String name, String path) {
  File('${dir.path}/$name').writeAsStringSync(
    '<svg viewBox="0 0 1000 1000"><path d="$path"/></svg>',
  );
}
