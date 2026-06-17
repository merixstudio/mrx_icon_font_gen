import 'dart:async';
import 'dart:io';

class DirectoryScanner {
  final String path;

  DirectoryScanner({
    this.path = '.',
  });

  Future<List<File>> scanPath({String pattern = r'\.svg$'}) async {
    final FileSystemEntityType entityType = FileSystemEntity.typeSync(path);
    switch (entityType) {
      case FileSystemEntityType.directory:
        return scanDir(Directory(path), pattern);
      case FileSystemEntityType.file:
        return [
          File(path),
        ];
      default:
        return [];
    }
  }

  Future<List<File>> scanDir(Directory dir, String pattern) {
    final Completer<List<File>> completer = Completer<List<File>>();
    final Stream<FileSystemEntity> lister = dir.list(recursive: true);
    final RegExp filter = RegExp(
      pattern,
      caseSensitive: false,
    );
    final List<File> files = [];
    lister.listen(
      (FileSystemEntity file) {
        if (file is! File || !filter.hasMatch(file.path)) {
          return;
        }
        files.add(file);
      },
      onError: (error) => stderr.writeln(error),
      onDone: () {
        // Sort alphabetically by path so the icon order (and therefore the
        // assigned code points, font glyph order and generated Dart fields) is
        // deterministic regardless of the filesystem's listing order. This
        // keeps git diffs minimal when icons are added or removed.
        files.sort((File a, File b) => a.path.compareTo(b.path));
        completer.complete(files);
      },
    );
    return completer.future;
  }
}
