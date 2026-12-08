import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:voleiin/features/auth/domain/legal_document.dart';
import 'package:voleiin/features/auth/domain/legal_markdown.dart';

/// Cópias dos textos legais (docs/legal/README.md, "Cópias e teste"): o app e
/// as páginas mostram o mesmo texto da fonte, com a versão do servidor.
/// Roda a partir de app/, como o `flutter test`.
void main() {
  final repo = Directory.current.parent.path;

  String read(String path) => File('$repo/$path').readAsStringSync();

  /// Versão de cada documento na última migração que recria
  /// `current_terms_versions()`.
  Map<String, String> serverVersions() {
    final migrations =
        Directory('$repo/supabase/migrations')
            .listSync()
            .whereType<File>()
            .where((f) => f.path.endsWith('.sql'))
            .where(
              (f) => f.readAsStringSync().contains(
                'create or replace function public.current_terms_versions()',
              ),
            )
            .toList()
          ..sort((a, b) => a.path.compareTo(b.path));
    final sql = migrations.last.readAsStringSync();
    final pairs = RegExp(
      r"\('(\w+)'::public\.legal_document,\s*'([\d.]+)'::text\)",
    ).allMatches(sql);
    return {for (final m in pairs) m.group(1)!: m.group(2)!};
  }

  for (final document in LegalDocument.values) {
    final name = '${document.value}.md';

    group(document.value, () {
      final source = read('docs/legal/$name');

      test('as cópias do app e da página são iguais à fonte', () {
        expect(read('app/assets/legal/$name'), source);
        expect(read('web/legal/$name'), source);
      });

      test('a versão escrita é a de current_terms_versions()', () {
        final version = serverVersions()[document.value];
        expect(version, isNotNull);
        final line = parseLegalMarkdown(source).version;
        expect(line, startsWith('Versão $version · em vigor desde '));
        expect(line, matches(RegExp(r'em vigor desde \d{2}/\d{2}/\d{4}$')));
      });

      test('não sobrou nota de quem escreve nem marcador', () {
        final lines = source.split('\n');
        expect(lines.where((l) => l.startsWith('> ')), isEmpty);
        expect(source.contains('[A ESCREVER'), isFalse);
      });
    });
  }
}
