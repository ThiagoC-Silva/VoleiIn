import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/legal_document.dart';
import '../domain/legal_markdown.dart';

/// Texto definitivo de cada documento, lido do pacote do app, sem internet
/// (docs/ui/telas.md, 5.6). Os arquivos são cópias de docs/legal/
/// (scripts/sync-legal.sh).
final legalTextProvider = FutureProvider.family<LegalText, LegalDocument>((
  ref,
  document,
) async {
  final source = await rootBundle.loadString(
    'assets/legal/${document.value}.md',
  );
  return parseLegalMarkdown(source);
});
