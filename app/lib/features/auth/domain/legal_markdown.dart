import 'package:flutter/foundation.dart';

/// Texto legal lido do Markdown simples de docs/legal/README.md (D14).
@immutable
class LegalText {
  const LegalText({
    required this.title,
    required this.version,
    required this.blocks,
  });

  /// A primeira linha, sem o `# `.
  final String title;

  /// A terceira linha do arquivo ("Versão X.Y · em vigor desde dd/mm/aaaa").
  final String version;

  final List<LegalBlock> blocks;
}

@immutable
sealed class LegalBlock {
  const LegalBlock();
}

/// `## ` (nível 2) ou `### ` (nível 3).
final class LegalHeading extends LegalBlock {
  const LegalHeading(this.level, this.text);

  final int level;
  final String text;

  @override
  bool operator ==(Object other) =>
      other is LegalHeading && other.level == level && other.text == text;

  @override
  int get hashCode => Object.hash(level, text);

  @override
  String toString() => 'LegalHeading($level, $text)';
}

/// Linhas seguidas de texto, juntas com um espaço.
final class LegalParagraph extends LegalBlock {
  const LegalParagraph(this.text);

  final String text;

  @override
  bool operator ==(Object other) =>
      other is LegalParagraph && other.text == text;

  @override
  int get hashCode => text.hashCode;

  @override
  String toString() => 'LegalParagraph($text)';
}

/// Itens `- ` seguidos.
final class LegalList extends LegalBlock {
  const LegalList(this.items);

  final List<String> items;

  @override
  bool operator ==(Object other) =>
      other is LegalList && listEquals(other.items, items);

  @override
  int get hashCode => Object.hashAll(items);

  @override
  String toString() => 'LegalList($items)';
}

/// Lê o texto: a linha 1 é o título, a 3 é a versão, e o resto vira blocos.
/// Qualquer outro sinal (negrito, link, `####`) fica como texto do parágrafo.
LegalText parseLegalMarkdown(String source) {
  final lines = source
      .replaceAll('\r\n', '\n')
      .split('\n')
      .map((l) => l.trimRight())
      .toList();
  String at(int i) => i < lines.length ? lines[i] : '';

  final first = at(0);
  final title = first.startsWith('# ') ? first.substring(2).trim() : first;
  final version = at(2).trim();

  final blocks = <LegalBlock>[];
  final paragraph = <String>[];
  final items = <String>[];

  void flush() {
    if (paragraph.isNotEmpty) {
      blocks.add(LegalParagraph(paragraph.join(' ')));
      paragraph.clear();
    }
    if (items.isNotEmpty) {
      blocks.add(LegalList(List.unmodifiable(items)));
      items.clear();
    }
  }

  for (final line in lines.skip(3)) {
    if (line.trim().isEmpty) {
      flush();
    } else if (line.startsWith('### ')) {
      flush();
      blocks.add(LegalHeading(3, line.substring(4).trim()));
    } else if (line.startsWith('## ')) {
      flush();
      blocks.add(LegalHeading(2, line.substring(3).trim()));
    } else if (line.startsWith('- ')) {
      if (paragraph.isNotEmpty) flush();
      items.add(line.substring(2).trim());
    } else {
      if (items.isNotEmpty) flush();
      paragraph.add(line.trim());
    }
  }
  flush();

  return LegalText(title: title, version: version, blocks: blocks);
}
