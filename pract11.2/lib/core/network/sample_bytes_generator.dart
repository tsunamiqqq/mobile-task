import 'dart:convert';
import 'dart:typed_data';

abstract final class SampleBytesGenerator {
  static final List<int> _crcTable = _buildCrcTable();

  static List<int> _buildCrcTable() {
    final table = List<int>.filled(256, 0);
    for (var n = 0; n < 256; n++) {
      var c = n;
      for (var k = 0; k < 8; k++) {
        if ((c & 1) != 0) {
          c = 0xedb88320 ^ (c >>> 1);
        } else {
          c = c >>> 1;
        }
      }
      table[n] = c;
    }
    return table;
  }

  static int _crc32(List<int> bytes) {
    var c = 0xffffffff;
    for (final b in bytes) {
      c = _crcTable[(c ^ b) & 0xff] ^ (c >>> 8);
    }
    return (c ^ 0xffffffff) & 0xffffffff;
  }

  static int _adler32(List<int> data) {
    var a = 1;
    var b = 0;
    const mod = 65521;
    for (final byte in data) {
      a = (a + byte) % mod;
      b = (b + a) % mod;
    }
    return ((b << 16) | a) & 0xffffffff;
  }

  static List<int> _uint32Be(int value) {
    return [
      (value >> 24) & 0xff,
      (value >> 16) & 0xff,
      (value >> 8) & 0xff,
      value & 0xff,
    ];
  }

  static List<int> _makeChunk(String type, List<int> data) {
    final typeBytes = ascii.encode(type);
    final crcInput = <int>[...typeBytes, ...data];
    final crc = _crc32(crcInput);
    return <int>[
      ..._uint32Be(data.length),
      ...typeBytes,
      ...data,
      ..._uint32Be(crc),
    ];
  }

  static List<int> _zlibStore(List<int> raw) {
    final out = <int>[0x78, 0x01];
    const maxBlock = 65535;
    var offset = 0;
    while (offset < raw.length) {
      final remaining = raw.length - offset;
      final blockLen = remaining > maxBlock ? maxBlock : remaining;
      final isFinal = offset + blockLen >= raw.length ? 1 : 0;
      final nlen = (~blockLen) & 0xffff;
      out.add(isFinal);
      out.add(blockLen & 0xff);
      out.add((blockLen >> 8) & 0xff);
      out.add(nlen & 0xff);
      out.add((nlen >> 8) & 0xff);
      out.addAll(raw.sublist(offset, offset + blockLen));
      offset += blockLen;
    }
    out.addAll(_uint32Be(_adler32(raw)));
    return out;
  }

  static Uint8List generateTealPng({
    int width = 160,
    int height = 100,
    int variant = 0,
    int targetMinBytes = 0,
  }) {
    final rawScanlines = <int>[];
    for (var y = 0; y < height; y++) {
      rawScanlines.add(0);
      final ny = y / (height - 1);
      for (var x = 0; x < width; x++) {
        final nx = x / (width - 1);
        int r;
        int g;
        int b;

        if (variant % 3 == 0) {
          final wave = ((nx * 6 + ny * 3) * 3.14159).abs() % 2;
          final glow = wave < 1 ? wave : 2 - wave;
          r = (8 + nx * 36 + glow * 18).round().clamp(0, 255);
          g = (77 + ny * 115 + glow * 26).round().clamp(0, 255);
          b = (74 + (1 - nx) * 95 + glow * 32).round().clamp(0, 255);
        } else if (variant % 3 == 1) {
          final dx = nx - 0.5;
          final dy = ny - 0.45;
          final dist = (dx * dx + dy * dy) * 3.5;
          final ring = (1 - dist).clamp(0.0, 1.0);
          r = (14 + ring * 70).round().clamp(0, 255);
          g = (95 + ring * 125).round().clamp(0, 255);
          b = (92 + ring * 110 + nx * 24).round().clamp(0, 255);
        } else {
          final stripe = ((x ~/ 12 + y ~/ 12) % 2 == 0) ? 16 : 0;
          r = (18 + ny * 48 + stripe).round().clamp(0, 255);
          g = (112 + nx * 92 + stripe).round().clamp(0, 255);
          b = (104 + (1 - ny) * 86 + stripe).round().clamp(0, 255);
        }

        rawScanlines.add(r);
        rawScanlines.add(g);
        rawScanlines.add(b);
      }
    }

    final ihdr = <int>[
      ..._uint32Be(width),
      ..._uint32Be(height),
      8,
      2,
      0,
      0,
      0,
    ];

    final idatData = _zlibStore(rawScanlines);

    final png = <int>[
      137,
      80,
      78,
      71,
      13,
      10,
      26,
      10,
      ..._makeChunk('IHDR', ihdr),
      ..._makeChunk('IDAT', idatData),
    ];

    if (targetMinBytes > png.length + 24) {
      final padLen = targetMinBytes - png.length - 24;
      final padBytes = List<int>.filled(padLen, 0x20);
      png.addAll(_makeChunk('tEXt', <int>[...ascii.encode('Comment'), 0, ...padBytes]));
    }

    png.addAll(_makeChunk('IEND', const []));
    return Uint8List.fromList(png);
  }

  static List<int> _uint16Le(int value) {
    return [
      value & 0xff,
      (value >> 8) & 0xff,
    ];
  }

  static List<int> _uint32Le(int value) {
    return [
      value & 0xff,
      (value >> 8) & 0xff,
      (value >> 16) & 0xff,
      (value >> 24) & 0xff,
    ];
  }

  static String _toPdfAscii(String input) {
    const map = <String, String>{
      'А': 'A', 'а': 'a', 'Б': 'B', 'б': 'b', 'В': 'V', 'в': 'v',
      'Г': 'H', 'г': 'h', 'Ґ': 'G', 'ґ': 'g', 'Д': 'D', 'д': 'd',
      'Е': 'E', 'е': 'e', 'Є': 'Ye', 'є': 'ie', 'Ж': 'Zh', 'ж': 'zh',
      'З': 'Z', 'з': 'z', 'И': 'Y', 'и': 'y', 'І': 'I', 'і': 'i',
      'Ї': 'Yi', 'ї': 'i', 'Й': 'Y', 'й': 'i', 'К': 'K', 'к': 'k',
      'Л': 'L', 'л': 'l', 'М': 'M', 'м': 'm', 'Н': 'N', 'н': 'n',
      'О': 'O', 'о': 'o', 'П': 'P', 'п': 'p', 'Р': 'R', 'р': 'r',
      'С': 'S', 'с': 's', 'Т': 'T', 'т': 't', 'У': 'U', 'у': 'u',
      'Ф': 'F', 'ф': 'f', 'Х': 'Kh', 'х': 'kh', 'Ц': 'Ts', 'ц': 'ts',
      'Ч': 'Ch', 'ч': 'ch', 'Ш': 'Sh', 'ш': 'sh', 'Щ': 'Shch', 'щ': 'shch',
      'Ь': '', 'ь': '', 'Ю': 'Yu', 'ю': 'iu', 'Я': 'Ya', 'я': 'ia',
      'Ё': 'Yo', 'ё': 'yo', 'Ы': 'Y', 'ы': 'y', 'Э': 'E', 'э': 'e',
      'Ъ': '', 'ъ': '',
    };
    final out = StringBuffer();
    for (final rune in input.runes) {
      final ch = String.fromCharCode(rune);
      if (map.containsKey(ch)) {
        out.write(map[ch]);
      } else if (rune >= 32 && rune <= 126) {
        if (ch == '(' || ch == ')' || ch == r'\') {
          out.write(r'\');
        }
        out.write(ch);
      } else {
        out.write(' ');
      }
    }
    return out.toString();
  }

  static Uint8List generateSamplePdfBytes({
    required String title,
    required String body,
    int targetBytes = 420 * 1024,
  }) {
    final safeTitle = _toPdfAscii(title);
    final safeBody = _toPdfAscii(body);
    final streamText = 'BT\n'
        '/F1 18 Tf\n'
        '50 780 Td\n'
        '($safeTitle) Tj\n'
        '/F1 12 Tf\n'
        '0 -32 Td\n'
        '($safeBody) Tj\n'
        '0 -24 Td\n'
        '(OceanDrive Cloud File Manager - Practice 11.2) Tj\n'
        'ET\n';
    final streamBytes = ascii.encode(streamText);

    final out = <int>[];
    final offsets = <int>[0];

    void addAscii(String text) {
      out.addAll(ascii.encode(text));
    }

    addAscii('%PDF-1.4\n');

    offsets.add(out.length);
    addAscii('1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n');

    offsets.add(out.length);
    addAscii('2 0 obj\n<< /Type /Pages /Kids [3 0 R] /Count 1 >>\nendobj\n');

    offsets.add(out.length);
    addAscii(
      '3 0 obj\n'
      '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] '
      '/Resources << /Font << /F1 4 0 R >> >> /Contents 5 0 R >>\n'
      'endobj\n',
    );

    offsets.add(out.length);
    addAscii(
      '4 0 obj\n'
      '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>\n'
      'endobj\n',
    );

    offsets.add(out.length);
    addAscii('5 0 obj\n<< /Length ${streamBytes.length} >>\nstream\n');
    out.addAll(streamBytes);
    addAscii('endstream\nendobj\n');

    const estimatedTrailerLen = 220;
    if (targetBytes > out.length + estimatedTrailerLen) {
      var remaining = targetBytes - out.length - estimatedTrailerLen;
      final padLine = ascii.encode('%${' ' * 78}\n');
      while (remaining >= padLine.length) {
        out.addAll(padLine);
        remaining -= padLine.length;
      }
      if (remaining > 2) {
        out.add(0x25);
        out.addAll(List<int>.filled(remaining - 2, 0x20));
        out.add(0x0A);
      }
    }

    final xrefOffset = out.length;
    addAscii('xref\n0 ${offsets.length}\n');
    addAscii('0000000000 65535 f \n');
    for (var i = 1; i < offsets.length; i++) {
      addAscii('${offsets[i].toString().padLeft(10, '0')} 00000 n \n');
    }
    addAscii(
      'trailer\n'
      '<< /Size ${offsets.length} /Root 1 0 R >>\n'
      'startxref\n'
      '$xrefOffset\n'
      '%%EOF\n',
    );

    return Uint8List.fromList(out);
  }

  static Uint8List generateSampleTextBytes({
    required String content,
    int targetBytes = 180 * 1024,
  }) {
    final encoded = utf8.encode(content);
    if (encoded.length >= targetBytes) {
      return Uint8List.fromList(encoded);
    }
    final result = Uint8List(targetBytes);
    result.setRange(0, encoded.length, encoded);
    result.fillRange(encoded.length, targetBytes, 0x20);
    return result;
  }

  static Uint8List generateBinaryArchiveBytes({int targetBytes = 640 * 1024}) {
    final readmeBytes = utf8.encode(
      'OceanDrive Release Assets Backup\n'
      'Practice 11.2 - Dio File Transfer Manager\n',
    );
    const overhead = 260;
    final payloadSize = (targetBytes - readmeBytes.length - overhead) > 64
        ? (targetBytes - readmeBytes.length - overhead)
        : 64;
    final payloadBytes = Uint8List(payloadSize);
    for (var i = 0; i < payloadSize; i++) {
      payloadBytes[i] = (i * 31 + 17) & 0xff;
    }

    final entries = <({String name, List<int> data})>[
      (name: 'README.txt', data: readmeBytes),
      (name: 'assets_backup.bin', data: payloadBytes),
    ];

    final out = <int>[];
    final centralDir = <int>[];

    for (final entry in entries) {
      final nameBytes = utf8.encode(entry.name);
      final crc = _crc32(entry.data);
      final size = entry.data.length;
      final localHeaderOffset = out.length;

      out
        ..addAll(_uint32Le(0x04034b50))
        ..addAll(_uint16Le(20))
        ..addAll(_uint16Le(0))
        ..addAll(_uint16Le(0))
        ..addAll(_uint16Le(0))
        ..addAll(_uint16Le(0))
        ..addAll(_uint32Le(crc))
        ..addAll(_uint32Le(size))
        ..addAll(_uint32Le(size))
        ..addAll(_uint16Le(nameBytes.length))
        ..addAll(_uint16Le(0))
        ..addAll(nameBytes)
        ..addAll(entry.data);

      centralDir
        ..addAll(_uint32Le(0x02014b50))
        ..addAll(_uint16Le(20))
        ..addAll(_uint16Le(20))
        ..addAll(_uint16Le(0))
        ..addAll(_uint16Le(0))
        ..addAll(_uint16Le(0))
        ..addAll(_uint16Le(0))
        ..addAll(_uint32Le(crc))
        ..addAll(_uint32Le(size))
        ..addAll(_uint32Le(size))
        ..addAll(_uint16Le(nameBytes.length))
        ..addAll(_uint16Le(0))
        ..addAll(_uint16Le(0))
        ..addAll(_uint16Le(0))
        ..addAll(_uint16Le(0))
        ..addAll(_uint32Le(0))
        ..addAll(_uint32Le(localHeaderOffset))
        ..addAll(nameBytes);
    }

    final cdOffset = out.length;
    out.addAll(centralDir);
    out
      ..addAll(_uint32Le(0x06054b50))
      ..addAll(_uint16Le(0))
      ..addAll(_uint16Le(0))
      ..addAll(_uint16Le(entries.length))
      ..addAll(_uint16Le(entries.length))
      ..addAll(_uint32Le(centralDir.length))
      ..addAll(_uint32Le(cdOffset))
      ..addAll(_uint16Le(0));

    return Uint8List.fromList(out);
  }
}