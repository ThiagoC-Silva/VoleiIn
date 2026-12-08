import 'package:flutter_test/flutter_test.dart';
import 'package:voleiin/features/auth/domain/legal_markdown.dart';

/// Leitor do Markdown simples dos textos legais (docs/legal/README.md, D14).
void main() {
  test('título, versão, seções, subseções, parágrafos e listas', () {
    const source = '''
# Termos de Uso do VoleiIn

Versão 1.0 · em vigor desde 17/12/2026

Primeiro parágrafo,
que continua na linha seguinte.

## 1. Seção

### Subseção

- Item um
- Item dois
continuação não é item

Último parágrafo.
''';

    final text = parseLegalMarkdown(source);

    expect(text.title, 'Termos de Uso do VoleiIn');
    expect(text.version, 'Versão 1.0 · em vigor desde 17/12/2026');
    expect(text.blocks, const [
      LegalParagraph('Primeiro parágrafo, que continua na linha seguinte.'),
      LegalHeading(2, '1. Seção'),
      LegalHeading(3, 'Subseção'),
      LegalList(['Item um', 'Item dois']),
      LegalParagraph('continuação não é item'),
      LegalParagraph('Último parágrafo.'),
    ]);
  });

  test('sinais fora do formato aparecem como texto', () {
    final text = parseLegalMarkdown(
      '# T\n\nVersão 1.0\n\n**negrito** e [link](x)\n#### quatro\n',
    );

    expect(text.blocks, const [
      LegalParagraph('**negrito** e [link](x) #### quatro'),
    ]);
  });

  test('aceita fim de linha do Windows e espaços sobrando', () {
    final text = parseLegalMarkdown(
      '# T\r\n\r\nVersão 1.0\r\n\r\n## Seção  \r\n-   item  \r\n',
    );

    expect(text.version, 'Versão 1.0');
    expect(text.blocks, const [
      LegalHeading(2, 'Seção'),
      LegalList(['item']),
    ]);
  });
}
