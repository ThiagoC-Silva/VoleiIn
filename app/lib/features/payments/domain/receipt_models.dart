import 'dart:typed_data';

import '../../../core/errors/error_code.dart';
import '../../../core/receipt_picker.dart';
import '../../../core/uuid.dart';
import '../../games/domain/charge_models.dart';

/// Enum `receipt_status` do banco (docs/modelo-dados.md, seção 3).
enum ReceiptStatus {
  underReview('under_review'),
  approved('approved'),
  rejected('rejected');

  const ReceiptStatus(this.value);

  /// Valor do banco.
  final String value;

  static ReceiptStatus parse(String value) =>
      values.firstWhere((status) => status.value == value);
}

/// Enum `receipt_rejection_reason` do banco.
enum ReceiptRejectionReason {
  duplicateTransaction('duplicate_transaction'),
  receiverRejected('receiver_rejected');

  const ReceiptRejectionReason(this.value);

  /// Valor do banco.
  final String value;

  static ReceiptRejectionReason parse(String value) =>
      values.firstWhere((reason) => reason.value == value);
}

/// O motivo de o app não ter lido o comprovante, em `validation.skipped`
/// (docs/comprovantes-ia.md, seção 5).
enum ReceiptSkipReason {
  apiFailed('api_failed'),
  readLimit('read_limit'),
  fileNotSupported('file_not_supported');

  const ReceiptSkipReason(this.value);

  final String value;

  static ReceiptSkipReason? tryParse(Object? value) {
    for (final reason in values) {
      if (reason.value == value) return reason;
    }
    return null;
  }
}

/// `receipts.validation`: o resultado de cada condição da RN88, gravado pelo
/// servidor. Nulo é "não lido" (docs/comprovantes-ia.md, seção 5).
class ReceiptValidation {
  const ReceiptValidation({
    this.amount,
    this.recipient,
    this.paidAt,
    this.transactionId,
    this.skipped,
  });

  factory ReceiptValidation.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const ReceiptValidation();
    return ReceiptValidation(
      amount: json['amount'] as bool?,
      recipient: json['recipient'] as bool?,
      paidAt: json['paid_at'] as bool?,
      transactionId: json['transaction_id'] as bool?,
      skipped: ReceiptSkipReason.tryParse(json['skipped']),
    );
  }

  final bool? amount;
  final bool? recipient;
  final bool? paidAt;
  final bool? transactionId;

  /// Preenchido quando não houve leitura, com as quatro nulas.
  final ReceiptSkipReason? skipped;

  @override
  bool operator ==(Object other) =>
      other is ReceiptValidation &&
      other.amount == amount &&
      other.recipient == recipient &&
      other.paidAt == paidAt &&
      other.transactionId == transactionId &&
      other.skipped == skipped;

  @override
  int get hashCode =>
      Object.hash(amount, recipient, paidAt, transactionId, skipped);
}

/// Uma linha da lista de comprovantes do valor a pagar (docs/ui/telas.md,
/// 9.2).
class ReceiptSummary {
  const ReceiptSummary({
    required this.id,
    required this.status,
    required this.createdAt,
    this.rejectionReason,
    this.receiverNote,
  });

  final String id;
  final ReceiptStatus status;
  final DateTime createdAt;
  final ReceiptRejectionReason? rejectionReason;
  final String? receiverNote;
}

/// O comprovante como a tela o lê (docs/ui/telas.md, 9.4). O RLS só o
/// devolve ao pagador e ao recebedor gravado nele (RF87).
class ReceiptDetail {
  const ReceiptDetail({
    required this.id,
    required this.chargeId,
    required this.status,
    required this.viewerIsReceiver,
    required this.payerId,
    required this.payerName,
    this.payerPhotoPath,
    required this.receiverId,
    required this.receiverName,
    required this.receiverFullName,
    this.receiverPhotoPath,
    required this.amountCents,
    required this.startsAt,
    required this.locationName,
    this.storagePath,
    required this.mimeType,
    this.fileDeletedAt,
    required this.validation,
    this.extractedAmountCents,
    this.extractedPaidAt,
    this.extractedRecipientName,
    this.extractedRecipientKey,
    this.transactionId,
    this.rejectionReason,
    this.receiverNote,
    this.decidedAt,
    this.decidedByName,
    required this.createdAt,
  });

  final String id;
  final String chargeId;
  final ReceiptStatus status;

  /// Quem lê é o `receiver_id` do comprovante: vê a conferência e decide.
  final bool viewerIsReceiver;
  final String payerId;

  /// `coalesce(nickname, name)` (RN100).
  final String payerName;
  final String? payerPhotoPath;
  final String receiverId;

  /// `coalesce(nickname, name)` (RN100).
  final String receiverName;

  /// `profiles.name`, o nome que a RN88b confere: o esperado de **Quem
  /// recebeu**.
  final String receiverFullName;
  final String? receiverPhotoPath;

  /// O valor a pagar.
  final int amountCents;

  /// O início do jogo: o esperado de **Data e hora** (RN88c).
  final DateTime startsAt;
  final String locationName;

  /// Nulo depois que o arquivo é apagado (RN91).
  final String? storagePath;
  final String mimeType;
  final DateTime? fileDeletedAt;
  final ReceiptValidation validation;
  final int? extractedAmountCents;
  final DateTime? extractedPaidAt;
  final String? extractedRecipientName;
  final String? extractedRecipientKey;
  final String? transactionId;
  final ReceiptRejectionReason? rejectionReason;
  final String? receiverNote;
  final DateTime? decidedAt;

  /// Nulo na decisão automática.
  final String? decidedByName;
  final DateTime createdAt;

  bool get isPdf => mimeType == ReceiptFile.pdfType;
}

/// A resposta de `process-receipt` (docs/contratos-api.md, seção 8).
class ReceiptResult {
  const ReceiptResult({
    required this.receiptId,
    required this.status,
    required this.chargeStatus,
    required this.autoReadsUsed,
  });

  factory ReceiptResult.fromJson(Map<String, dynamic> json) => ReceiptResult(
    receiptId: json['receipt_id'] as String,
    status: ReceiptStatus.parse(json['result'] as String),
    chargeStatus: ChargeStatus.parse(json['charge_status'] as String),
    autoReadsUsed: json['auto_reads_used'] as int,
  );

  final String receiptId;

  /// `rejected` é sempre o ID repetido (`DUPLICATE_TRANSACTION`).
  final ReceiptStatus status;
  final ChargeStatus chargeStatus;
  final int autoReadsUsed;
}

/// O arquivo escolhido, conferido contra a RN87 antes do envio: o tipo pelos
/// primeiros bytes, como no `process-receipt` (docs/comprovantes-ia.md, seção
/// 2), e o tamanho. O nome não decide: a galeria do Android já devolveu um
/// JPEG com o nome `.png` (09/12/2026), que o servidor recusaria.
class ReceiptFile {
  const ReceiptFile._({
    required this.name,
    required this.bytes,
    required this.extension,
    required this.mimeType,
  });

  /// Lança `AppException(receiptTypeInvalid)` ou `(receiptTooLarge)`
  /// (docs/ui/telas.md, 9.3).
  factory ReceiptFile.fromPicked(PickedFile file) {
    final mimeType = sniffType(file.bytes);
    if (mimeType == null) {
      throw const AppException(ErrorCode.receiptTypeInvalid);
    }
    if (file.bytes.length > maxBytes) {
      throw const AppException(ErrorCode.receiptTooLarge);
    }
    return ReceiptFile._(
      name: file.name,
      bytes: file.bytes,
      extension: _extensions[mimeType]!,
      mimeType: mimeType,
    );
  }

  /// O tipo pelos primeiros bytes, ou nulo se não for um dos aceitos. As
  /// mesmas assinaturas do `sniffType` do `process-receipt`.
  static String? sniffType(Uint8List bytes) {
    bool startsWith(List<int> prefix, [int offset = 0]) {
      if (bytes.length < offset + prefix.length) return false;
      for (var i = 0; i < prefix.length; i++) {
        if (bytes[offset + i] != prefix[i]) return false;
      }
      return true;
    }

    String ascii(int start, int end) => end <= bytes.length
        ? String.fromCharCodes(bytes.sublist(start, end))
        : '';

    if (startsWith(const [0xFF, 0xD8, 0xFF])) return 'image/jpeg';
    if (startsWith(const [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A])) {
      return 'image/png';
    }
    if (ascii(0, 4) == 'RIFF' && ascii(8, 12) == 'WEBP') return 'image/webp';
    if (ascii(0, 5) == '%PDF-') return pdfType;
    if (ascii(4, 8) == 'ftyp' && _heicBrands.contains(ascii(8, 12))) {
      return 'image/heic';
    }
    return null;
  }

  /// 10 MB (RN87; `receipts.size_bytes`).
  static const maxBytes = 10 * 1024 * 1024;

  static const pdfType = 'application/pdf';

  /// A extensão do caminho no bucket, por tipo.
  static const _extensions = {
    'image/jpeg': 'jpg',
    'image/png': 'png',
    'image/webp': 'webp',
    'image/heic': 'heic',
    pdfType: 'pdf',
  };

  static const _heicBrands = {
    'heic', 'heix', 'hevc', 'hevx', 'heim', 'heis', 'mif1', 'msf1', //
  };

  final String name;
  final Uint8List bytes;
  final String extension;
  final String mimeType;

  bool get isPdf => mimeType == pdfType;

  int get size => bytes.length;
}

/// O caminho no bucket `receipts`: `{charge_id}/{uuid}.{ext}`, sempre com um
/// nome novo (docs/modelo-dados.md, seção 7; telas.md, 9.3).
String receiptStoragePath(String chargeId, String extension) =>
    '$chargeId/${uuidV4()}.$extension';
