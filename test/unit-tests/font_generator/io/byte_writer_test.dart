import 'dart:typed_data';

import 'package:mrx_icon_font_gen/mrx_icon_font_gen.dart';
import 'package:test/test.dart';

void main() {
  group('Primitive writers', () {
    test('writeUint8 keeps only the low byte', () {
      final ByteWriter writer = ByteWriter()..writeUint8(0x1FF);
      expect(writer.toBytes(), equals(Uint8List.fromList([0xFF])));
    });

    test('writeUint16 is big-endian', () {
      final ByteWriter writer = ByteWriter()..writeUint16(0x1234);
      expect(writer.toBytes(), equals(Uint8List.fromList([0x12, 0x34])));
    });

    test("writeInt16 writes negatives in two's complement", () {
      final ByteWriter writer = ByteWriter()..writeInt16(-150);
      expect(writer.toBytes(), equals(Uint8List.fromList([0xFF, 0x6A])));
    });

    test('writeUint32 is big-endian', () {
      final ByteWriter writer = ByteWriter()..writeUint32(0x5F0F3CF5);
      expect(
        writer.toBytes(),
        equals(Uint8List.fromList([0x5F, 0x0F, 0x3C, 0xF5])),
      );
    });

    test('writeTag writes four ASCII bytes', () {
      final ByteWriter writer = ByteWriter()..writeTag('head');
      expect(
        writer.toBytes(),
        equals(Uint8List.fromList('head'.codeUnits)),
      );
    });

    test('writeTag pads short tags with spaces', () {
      final ByteWriter writer = ByteWriter()..writeTag('OS/2');
      final ByteWriter shortWriter = ByteWriter()..writeTag('cvt');
      expect(writer.toBytes().length, equals(4));
      expect(
        shortWriter.toBytes(),
        equals(Uint8List.fromList('cvt '.codeUnits)),
      );
    });

    test('writeFixed writes whole and fraction as two uint16s', () {
      final ByteWriter writer = ByteWriter()..writeFixed(1, 0);
      expect(
        writer.toBytes(),
        equals(Uint8List.fromList([0x00, 0x01, 0x00, 0x00])),
      );
    });
  });

  group('padTo4', () {
    test('pads to a 4-byte boundary with zeros', () {
      final ByteWriter writer = ByteWriter()
        ..writeUint8(1)
        ..padTo4();
      expect(writer.toBytes(), equals(Uint8List.fromList([1, 0, 0, 0])));
    });

    test('does nothing when already aligned', () {
      final ByteWriter writer = ByteWriter()
        ..writeUint32(1)
        ..padTo4();
      expect(writer.length, equals(4));
    });
  });

  group('tableChecksum', () {
    test('sums aligned 32-bit words modulo 2^32', () {
      final Uint8List data =
          Uint8List.fromList([0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x02]);
      expect(ByteWriter.tableChecksum(data), equals(3));
    });

    test('treats trailing bytes as zero-padded', () {
      final Uint8List data = Uint8List.fromList([0x00, 0x00, 0x00, 0x01, 0xFF]);
      // Second word is 0xFF000000.
      expect(ByteWriter.tableChecksum(data), equals(0xFF000001));
    });

    test('wraps around at 2^32', () {
      final Uint8List data =
          Uint8List.fromList([0xFF, 0xFF, 0xFF, 0xFF, 0x00, 0x00, 0x00, 0x02]);
      expect(ByteWriter.tableChecksum(data), equals(1));
    });
  });
}
