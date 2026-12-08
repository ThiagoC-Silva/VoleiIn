import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/inner_app_bar.dart';
import '../../../shared/widgets/state_views.dart';
import '../data/legal_text_repository.dart';
import '../domain/legal_document.dart';
import '../domain/legal_markdown.dart';
import 'legal_document_label.dart';

/// Texto de um documento (docs/ui/telas.md, 5.6; termsDocument.png): o
/// arquivo de docs/legal/ copiado para o app, no Markdown simples da D14.
class TermsDocumentScreen extends ConsumerWidget {
  const TermsDocumentScreen({required this.document, super.key});

  /// Valor do enum `legal_document`, vindo da rota.
  final String document;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final legal = LegalDocument.fromValue(document);

    if (legal == null) {
      return Scaffold(
        appBar: InnerAppBar(title: ''),
        body: EmptyState(
          icon: Symbols.search_off,
          title: l10n.errorNotFound,
          body: '',
        ),
      );
    }

    final text = ref.watch(legalTextProvider(legal));
    return Scaffold(
      appBar: InnerAppBar(title: legalDocumentLabel(l10n, legal)),
      body: switch (text) {
        AsyncData(:final value) => _LegalBody(text: value),
        AsyncError(:final error) => ErrorStateView(
          error: error,
          onRetry: () => ref.invalidate(legalTextProvider(legal)),
        ),
        _ => const LoadingState(),
      },
    );
  }
}

/// O título não se repete (está na barra); a versão vira o subtítulo.
class _LegalBody extends StatelessWidget {
  const _LegalBody({required this.text});

  final LegalText text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    final muted = theme.colorScheme.onSurfaceVariant;
    final body = textTheme.bodyMedium;

    Widget block(LegalBlock block) => switch (block) {
      LegalHeading(level: 2, :final text) => Text(
        text,
        style: textTheme.titleLarge,
      ),
      LegalHeading(:final text) => Text(text, style: textTheme.titleMedium),
      LegalParagraph(:final text) => Text(text, style: body),
      LegalList(:final items) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (i, item) in items.indexed)
            Padding(
              padding: EdgeInsets.only(top: i == 0 ? 0 : 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('•  ', style: body),
                  Expanded(child: Text(item, style: body)),
                ],
              ),
            ),
        ],
      ),
    };

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Text(text.version, style: textTheme.bodySmall?.copyWith(color: muted)),
        for (final b in text.blocks) ...[
          SizedBox(height: b is LegalHeading ? 20 : 12),
          block(b),
        ],
      ],
    );
  }
}
