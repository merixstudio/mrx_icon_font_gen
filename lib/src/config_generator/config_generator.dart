import 'dart:convert';
import 'dart:io';

import 'package:mrx_icon_font_gen/src/config_generator/model/generator_options.dart';
import 'package:mrx_icon_font_gen/src/config_generator/model/glyph_definition.dart';
import 'package:mrx_icon_font_gen/src/config_generator/model/icon_file.dart';
import 'package:path/path.dart' as p;

class ConfigGenerator {
  final GeneratorOptions options;
  final List<IconFile> files;

  ConfigGenerator({
    required this.options,
    required this.files,
  });

  void generate() {
    final File configFile = File(p.join(options.outConfig, 'config.json'));
    if (!configFile.existsSync()) {
      configFile.createSync(
        recursive: true,
      );
    }
    configFile.writeAsStringSync(
      _buildJson(buildDefinitions()),
      flush: true,
    );
  }

  /// Resolves every parsed [files] entry into a [GlyphDefinition], assigning a
  /// Dart-safe name (de-duplicating collisions) and a sequential code point
  /// starting at `0xE800`.
  ///
  /// The result is the single source of truth for names and code points shared
  /// by the `config.json`, the offline TTF font and the generated Dart class.
  List<GlyphDefinition> buildDefinitions() {
    int code = 0xE800;
    final Set<String> usedNames = {};
    final List<GlyphDefinition> definitions = [];
    final int prefixLength = p.canonicalize(options.from).length + 1;
    for (final IconFile file in files) {
      String name = _convertToDartName(
        file.file.absolute.path.substring(prefixLength),
      );
      if (usedNames.contains(name)) {
        int i = 2;
        while (usedNames.contains('$name$i')) {
          i++;
        }
        name += i.toString();
      }
      usedNames.add(name);
      definitions.add(
        GlyphDefinition(
          uid: file.uid,
          name: name,
          code: code++,
          svgPath: file.svgPath,
          width: file.width.round(),
        ),
      );
    }
    return definitions;
  }

  String _buildJson(List<GlyphDefinition> definitions) {
    final List<Map<String, dynamic>> glyphs = [
      for (final GlyphDefinition definition in definitions)
        <String, dynamic>{
          'uid': definition.uid,
          'css': definition.name,
          'code': definition.code,
          'src': 'custom_icons',
          'selected': true,
          'svg': {
            'path': definition.svgPath.join(),
            'width': definition.width,
          },
          'search': [
            definition.name,
          ],
        },
    ];
    final Map<String, dynamic> config = {
      'name': options.className,
      'css_prefix_text': '',
      'css_use_suffix': false,
      'hinting': true,
      'units_per_em': 1000,
      'ascent': 850,
      'glyphs': glyphs,
    };

    return jsonEncode(config);
  }

  String _convertToDartName(String fileName) {
    final List<String> reservedKeywords = [
      'assert',
      'break',
      'case',
      'catch',
      'class',
      'const',
      'continue',
      'default',
      'do',
      'else',
      'enum',
      'extends',
      'false',
      'final',
      'finally',
      'for',
      'if',
      'in',
      'is',
      'new',
      'null',
      'rethrow',
      'return',
      'super',
      'switch',
      'this',
      'throw',
      'true',
      'try',
      'var',
      'void',
      'while',
      'with',
    ];

    String dartName = p
        .split(p.withoutExtension(fileName))
        .where((s) => s != '.')
        .join('_')
        .replaceAll(RegExp(r'[^\w]+'), '_')
        .replaceAll(RegExp('[_]+'), '_');
    // Add a letter 'i' in front if the name if it is a reserved keyword, or it
    // starts with a digit or an underscore.
    if (dartName.startsWith(RegExp(r'\d')) ||
        reservedKeywords.contains(dartName)) {
      dartName = 'i$dartName';
    }
    if (dartName.startsWith('_') || reservedKeywords.contains(dartName)) {
      dartName = 'i$dartName';
    }
    // Use "icon" as a name if all original characters are invalid and the final
    // converted name is an empty string.
    if (dartName.isEmpty) {
      dartName = 'icon';
    }
    return dartName;
  }
}
