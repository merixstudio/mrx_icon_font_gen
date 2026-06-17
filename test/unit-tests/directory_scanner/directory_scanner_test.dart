import 'dart:io';

import 'package:mrx_icon_font_gen/src/directory_scanner/directory_scanner.dart';
import 'package:test/test.dart';

void main() {
  group('scanPath', () {
    late Directory tempDir;

    setUp(() {
      tempDir = Directory.systemTemp.createTempSync('scanner_test');
    });

    tearDown(() {
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    });

    test('returns matching SVG files sorted alphabetically by path', () async {
      // Create the files in a deliberately non-alphabetical order.
      _writeSvg(tempDir, 'zebra.svg');
      _writeSvg(tempDir, 'apple.svg');
      _writeSvg(tempDir, 'mango.svg');
      // A nested file, plus a non-SVG file that must be ignored.
      Directory('${tempDir.path}/nested').createSync();
      _writeSvg(tempDir, 'nested/banana.svg');
      File('${tempDir.path}/notes.txt').writeAsStringSync('ignore me');

      final List<File> files =
          await DirectoryScanner(path: tempDir.path).scanPath();
      final List<String> paths = files.map((File f) => f.path).toList();

      // The returned paths are sorted alphabetically (deterministic order).
      expect(paths, equals([...paths]..sort()));
      // All four SVGs are included; the non-SVG file is ignored.
      expect(
        paths.map((String p) => p.split(Platform.pathSeparator).last),
        unorderedEquals(
          ['apple.svg', 'banana.svg', 'mango.svg', 'zebra.svg'],
        ),
      );
    });

    test('top-level matches come back in alphabetical order', () async {
      _writeSvg(tempDir, 'zebra.svg');
      _writeSvg(tempDir, 'apple.svg');
      _writeSvg(tempDir, 'mango.svg');

      final List<File> files =
          await DirectoryScanner(path: tempDir.path).scanPath();

      expect(
        files.map((File f) => f.path.split(Platform.pathSeparator).last),
        equals(['apple.svg', 'mango.svg', 'zebra.svg']),
      );
    });
  });
}

void _writeSvg(Directory dir, String relativePath) {
  File('${dir.path}/$relativePath').writeAsStringSync(
    '<svg viewBox="0 0 1000 1000"><path d="M0 0 L10 0 L10 10 Z"/></svg>',
  );
}
