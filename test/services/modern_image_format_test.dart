// JXL / AVIF 魔数识别测试。
//
// 这两类文件在 ZenFile 里既可能带正确扩展名，也可能是从压缩包/加密条目里
// 解出来的无扩展名文件。识别错会直接落到 engine 的 FileImage → 空白或
// 格式图标（Android 全版本都不认 JXL），所以魔数探测是渲染链路的第一道门。

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zenfile/services/heif_image_provider.dart';

void main() {
  late Directory tmp;

  setUp(() {
    tmp = Directory.systemTemp.createTempSync('zenfile_modern_img_');
  });

  tearDown(() {
    try {
      tmp.deleteSync(recursive: true);
    } catch (_) {}
  });

  File write(String name, List<int> bytes) {
    final f = File('${tmp.path}/$name');
    f.writeAsBytesSync(bytes);
    return f;
  }

  test('JXL 裸 codestream 魔数（FF 0A）可识别，含无扩展名文件', () {
    final f = write('cover', <int>[0xFF, 0x0A, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00]);
    expect(isJxlFile(f), isTrue);
  });

  test('JXL ISO BMFF 容器（ftyp jxl）可识别', () {
    final bytes = <int>[
      0x00, 0x00, 0x00, 0x0C, 0x66, 0x74, 0x79, 0x70, // ....ftyp
      0x6A, 0x78, 0x6C, 0x20, // 'jxl '
      0x00, 0x00, 0x00, 0x00,
    ];
    final f = write('page.bin', bytes);
    expect(isJxlFile(f), isTrue);
  });

  test('普通 JPEG 不被误判为 JXL/AVIF', () {
    final f = write('photo.jpg', <int>[
      0xFF, 0xD8, 0xFF, 0xE0, 0x00, 0x10, 0x4A, 0x46, 0x49, 0x46, 0x00, 0x01,
    ]);
    expect(isJxlFile(f), isFalse);
    expect(isAvifFile(f), isFalse);
  });

  test('AVIF ftyp brand 可识别（含无扩展名）', () {
    final bytes = <int>[
      0x00, 0x00, 0x00, 0x18, 0x66, 0x74, 0x79, 0x70, // ....ftyp
      0x61, 0x76, 0x69, 0x66, // 'avif'
      0x00, 0x00, 0x00, 0x00,
    ];
    final f = write('image', bytes);
    expect(isAvifFile(f), isTrue);
    expect(isJxlFile(f), isFalse); // AVIF 不被 JXL 抢走
  });

  test('扩展名为 .jxl 时即使内容是占位字节也走 JXL 解码', () {
    final f = write('thumbnail.jxl', <int>[1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12]);
    expect(isJxlFile(f), isTrue);
  });

  test('Uint8List 读取不越界：短文件安全返回 false', () {
    final f = write('short.bin', <int>[0xFF]);
    expect(isJxlFile(f), isFalse);
    expect(isAvifFile(f), isFalse);
  });
}
