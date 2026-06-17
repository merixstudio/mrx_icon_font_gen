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

  /// Writes the FlutterIcon-compatible `config.json` for [definitions].
  ///
  /// The definitions must be computed via [buildDefinitions] *before* calling
  /// this method, because writing the file would otherwise clobber the existing
  /// code-point mapping that [buildDefinitions] reads back.
  void generate(List<GlyphDefinition> definitions) {
    final File configFile = File(p.join(options.outConfig, 'config.json'));
    configFile.parent.createSync(recursive: true);
    configFile.writeAsStringSync(
      _buildJson(definitions),
      flush: true,
    );
  }

  /// The first code point assigned to icons (start of the Unicode private use
  /// area used by fontello/FlutterIcon).
  static const int _firstCode = 0xE800;

  /// Resolves every parsed [files] entry into a [GlyphDefinition], assigning a
  /// Dart-safe name (de-duplicating collisions) and a code point.
  ///
  /// Code points are persisted: an icon is identified by its content hash
  /// ([IconFile.uid]), and any uid found in an existing `config.json` keeps the
  /// code point it was previously given. Only new icons receive fresh code
  /// points, filling the lowest unused slots from `0xE800` upward. This keeps an
  /// icon's code point stable for its lifetime, so adding or removing icons does
  /// not renumber the others.
  ///
  /// The result is the single source of truth for names and code points shared
  /// by the `config.json`, the offline TTF font and the generated Dart class.
  List<GlyphDefinition> buildDefinitions() {
    final Map<String, int> persistedCodes = _loadPersistedCodes();
    final int prefixLength = p.canonicalize(options.from).length + 1;

    // Resolve a unique, Dart-safe name for each icon (in scan order, which the
    // directory scanner already sorts alphabetically).
    final Set<String> usedNames = {};
    final List<({IconFile file, String name})> entries = [];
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
      entries.add((file: file, name: name));
    }

    // Pass 1: reuse the persisted code point for every previously seen uid.
    final List<int?> codes = List<int?>.filled(entries.length, null);
    final Set<int> usedCodes = {};
    for (int i = 0; i < entries.length; i++) {
      final int? code = persistedCodes[entries[i].file.uid];
      if (code != null && !usedCodes.contains(code)) {
        codes[i] = code;
        usedCodes.add(code);
      }
    }

    // Pass 2: assign new icons the lowest unused code points.
    int next = _firstCode;
    for (int i = 0; i < entries.length; i++) {
      if (codes[i] != null) {
        continue;
      }
      while (usedCodes.contains(next)) {
        next++;
      }
      codes[i] = next;
      usedCodes.add(next);
      next++;
    }

    return [
      for (int i = 0; i < entries.length; i++)
        GlyphDefinition(
          uid: entries[i].file.uid,
          name: entries[i].name,
          code: codes[i]!,
          svgPath: entries[i].file.svgPath,
          width: entries[i].file.width.round(),
        ),
    ];
  }

  /// Reads the uid -> code point mapping from an existing `config.json`, if one
  /// is present. Returns an empty map on the first run or if the file cannot be
  /// parsed.
  Map<String, int> _loadPersistedCodes() {
    final File configFile = File(p.join(options.outConfig, 'config.json'));
    if (!configFile.existsSync()) {
      return {};
    }
    try {
      final dynamic decoded = jsonDecode(configFile.readAsStringSync());
      final Map<String, int> result = {};
      if (decoded is Map && decoded['glyphs'] is List) {
        for (final dynamic glyph in decoded['glyphs'] as List) {
          if (glyph is Map && glyph['uid'] is String && glyph['code'] is int) {
            result[glyph['uid'] as String] = glyph['code'] as int;
          }
        }
      }
      return result;
    } on Object catch (error) {
      stderr.writeln(
        'Could not read existing code points from config.json: $error',
      );
      return {};
    }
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
