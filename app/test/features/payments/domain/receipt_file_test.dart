import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:voleiin/core/errors/error_code.dart';
import 'package:voleiin/core/receipt_picker.dart';
import 'package:voleiin/features/payments/domain/receipt_models.dart';

/// `ReceiptFile.fromPicked`: o tipo sai dos primeiros bytes, como no
/// `process-receipt` (docs/comprovantes-ia.md, seção 2), e não do nome.
///
/// Bug de 09/12/2026, no build de release no celular: a galeria devolveu um
/// JPEG com o nome terminado em `.png`. O app enviou `image/png`, e o servidor,
/// que confere os bytes, respondeu `RECEIPT_TYPE_INVALID`.
void main() {
  Uint8List withHeader(List<int> header, [int size = 64]) {
    final bytes = Uint8List(size);
    bytes.setRange(0, header.length, header);
    return bytes;
  }

  final jpeg = withHeader(const [0xFF, 0xD8, 0xFF, 0xE1]);
  final png = withHeader(const [
    0x89,
    0x50,
    0x4E,
    0x47,
    0x0D,
    0x0A,
    0x1A,
    0x0A,
  ]);
  final webp = withHeader('RIFF\x00\x00\x00\x00WEBP'.codeUnits);
  final pdf = withHeader('%PDF-1.7'.codeUnits);
  final heic = withHeader('\x00\x00\x00\x18ftypheic'.codeUnits);

  ReceiptFile pick(String name, Uint8List bytes) =>
      ReceiptFile.fromPicked(PickedFile(name: name, bytes: bytes));

  test('um JPEG com o nome .png vai como image/jpeg, com a extensão jpg', () {
    final file = pick('Screenshot_20261209.png', jpeg);

    expect(file.mimeType, 'image/jpeg');
    expect(file.extension, 'jpg');
    expect(file.isPdf, isFalse);
  });

  test('cada tipo aceito pelos primeiros bytes, mesmo sem extensão', () {
    expect(
      [
        for (final bytes in [jpeg, png, webp, pdf, heic])
          (pick('arquivo', bytes).mimeType, pick('arquivo', bytes).extension),
      ],
      [
        ('image/jpeg', 'jpg'),
        ('image/png', 'png'),
        ('image/webp', 'webp'),
        ('application/pdf', 'pdf'),
        ('image/heic', 'heic'),
      ],
    );
    expect(pick('comprovante.pdf', pdf).isPdf, isTrue);
  });

  test('bytes de outro tipo, com o nome .pdf: receiptTypeInvalid', () {
    expect(
      () => pick('comprovante.pdf', Uint8List(1024)),
      throwsA(
        isA<AppException>().having(
          (e) => e.code,
          'code',
          ErrorCode.receiptTypeInvalid,
        ),
      ),
    );
  });

  test('arquivo vazio: receiptTypeInvalid', () {
    expect(
      () => pick('pix.png', Uint8List(0)),
      throwsA(
        isA<AppException>().having(
          (e) => e.code,
          'code',
          ErrorCode.receiptTypeInvalid,
        ),
      ),
    );
  });

  test('PDF acima de 10 MB: receiptTooLarge', () {
    expect(
      () => pick('grande.pdf', withHeader('%PDF-1.7'.codeUnits, 11 << 20)),
      throwsA(
        isA<AppException>().having(
          (e) => e.code,
          'code',
          ErrorCode.receiptTooLarge,
        ),
      ),
    );
  });
}
