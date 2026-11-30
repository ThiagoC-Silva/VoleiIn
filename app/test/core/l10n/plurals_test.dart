// U15 (docs/testes-referencia.md, 14.4): o zero usa a forma do plural.
//
// No português, a categoria `one` das regras de plural vale para 0 e 1, e o
// gerador do ARB transforma `=1{...}` em `one`. Sem um `=0{...}`, a contagem 0
// mostrava a forma do singular ("em 1 jogo"). Achado no M09 (29/11/2026).
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:voleiin/l10n/app_localizations_pt.dart';

void main() {
  final l10n = AppLocalizationsPt();

  test('U15: o resumo de Cobranças com zero usa o plural', () {
    expect(l10n.chargesToPayGames(0), 'em 0 jogos');
    expect(l10n.chargesToReceivePeople(0), 'de 0 pessoas');
    expect(l10n.chargesToPayGames(1), 'em 1 jogo');
    expect(l10n.chargesToReceivePeople(2), 'de 2 pessoas');
  });

  test('U15: todo plural com =1 também define =0', () {
    final source = File('lib/l10n/app_pt.arb').readAsStringSync();
    final arb = jsonDecode(source) as Map<String, dynamic>;
    final missing = [
      for (final entry in arb.entries)
        if (entry.value is String &&
            (entry.value as String).contains('=1{') &&
            !(entry.value as String).contains('=0{'))
          entry.key,
    ];
    expect(missing, isEmpty);
  });
}
