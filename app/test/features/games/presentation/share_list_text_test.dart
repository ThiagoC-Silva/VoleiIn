import 'package:flutter_test/flutter_test.dart';
import 'package:voleiin/features/games/domain/game_models.dart';
import 'package:voleiin/features/games/presentation/share_list_text.dart';

import '../../../helpers/games_fixtures.dart';
import '../../../helpers/groups_fixtures.dart';
import '../../../helpers/harness.dart';
import '../../../helpers/test_app.dart';

/// Cenário U17 de docs/testes-referencia.md, seção 15: o texto da lista
/// compartilhada (RF100; docs/copy.md, 11.5), letra por letra.
void main() {
  /// O jogo do exemplo do copy.md: Vôlei de Quinta, Quadra do Sesc, qui
  /// 19/11 das 20:00 às 22:00, 12 vagas, Ana, Brunão e Carlinha na lista e o
  /// Edu na espera. As linhas vêm fora de ordem, como o servidor pode
  /// devolver.
  GameDetail example({
    String? groupName = 'Vôlei de Quinta',
    List<WaitlistEntry>? waitlist,
  }) => game1(
    groupId: groupName == null ? null : quintaId,
    groupName: groupName,
    viewerId: brunoId,
    startsAt: DateTime.utc(2026, 11, 19, 23),
    endsAt: DateTime.utc(2026, 11, 20, 1),
    cancellationDeadline: DateTime.utc(2026, 11, 19, 21),
    participants: [
      participant(carlaId, 'Carlinha', minute: 9),
      participant(anaId, 'Ana'),
      participant(brunoId, 'Brunão', minute: 5),
    ],
    waitlist: waitlist ?? [waiting(eduId, 'Edu')],
  );

  test('U17: o exemplo do copy.md, letra por letra', () {
    expect(
      buildShareListText(l10nPt, example()),
      '*Quadra do Sesc*\n'
      'Vôlei de Quinta · qui, 19/11 · 20:00 às 22:00\n'
      '3 de 12 vagas\n'
      '\n'
      '1. Ana\n'
      '2. Brunão\n'
      '3. Carlinha\n'
      '\n'
      'Lista de espera\n'
      '1. Edu',
    );
  });

  test('U17: o avulso, com a 2ª linha sem o grupo', () {
    final lines = buildShareListText(
      l10nPt,
      example(groupName: null),
    ).split('\n');
    expect(lines[1], 'qui, 19/11 · 20:00 às 22:00');
  });

  test('U17: sem ninguém na espera, sem o bloco e sem linha em branco no '
      'fim', () {
    expect(
      buildShareListText(l10nPt, example(waitlist: const [])),
      '*Quadra do Sesc*\n'
      'Vôlei de Quinta · qui, 19/11 · 20:00 às 22:00\n'
      '3 de 12 vagas\n'
      '\n'
      '1. Ana\n'
      '2. Brunão\n'
      '3. Carlinha',
    );
  });

  test('U17: a espera também na ordem de entrada', () {
    final text = buildShareListText(
      l10nPt,
      example(
        waitlist: [
          waiting(diegoId, 'Diego', minute: 7),
          waiting(eduId, 'Edu', minute: 2),
        ],
      ),
    );
    expect(text, endsWith('Lista de espera\n1. Edu\n2. Diego'));
  });
}
