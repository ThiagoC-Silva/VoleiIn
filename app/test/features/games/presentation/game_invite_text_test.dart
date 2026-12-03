import 'package:flutter_test/flutter_test.dart';
import 'package:voleiin/core/format/date_time.dart';
import 'package:voleiin/features/games/presentation/game_invite_text.dart';

import '../../../helpers/games_fixtures.dart';
import '../../../helpers/test_app.dart';

/// Cenário U19 (a parte de `buildGameInviteShareText`) de
/// docs/testes-referencia.md, seção 16.5, com o exemplo de docs/copy.md, 12.3.
void main() {
  setUpAll(initTimeZones);

  test('U19: o texto do exemplo, letra por letra', () {
    // O avulso do seed num sábado, 05/12/2026, das 18:00 às 20:00 em
    // Fortaleza.
    final game = game1(
      id: standaloneId,
      groupId: null,
      groupName: null,
      locationName: 'Praia do Coqueiro',
      startsAt: DateTime.utc(2026, 12, 5, 21),
      endsAt: DateTime.utc(2026, 12, 5, 23),
      isGroupMember: false,
    );

    expect(
      buildGameInviteShareText(l10nPt, game, 'JogoAvulso01'),
      'Vôlei em Praia do Coqueiro, sáb, 05/12, das 18:00 às 20:00. Entre na '
      'lista pelo VoleiIn: https://convite.voleiin.com.br/j/JogoAvulso01',
    );
  });
}
