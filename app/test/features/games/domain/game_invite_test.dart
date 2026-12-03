import 'package:flutter_test/flutter_test.dart';
import 'package:voleiin/features/games/domain/game_invite.dart';
import 'package:voleiin/features/games/domain/game_models.dart';

/// Cenário U20 de docs/testes-referencia.md, seção 16.5: o pé da prévia do
/// convite de jogo, linha por linha da tabela de docs/ui/telas.md, 11.3.
void main() {
  final startsAt = DateTime.utc(2026, 12, 5, 21);
  final before = DateTime.utc(2026, 12, 5, 12);
  final after = DateTime.utc(2026, 12, 5, 22);

  GameInvitePreview preview({
    GameStatus status = GameStatus.open,
    bool isParticipant = false,
    bool onWaitlist = false,
  }) => GameInvitePreview(
    gameId: '00000000-0000-0000-0000-000000000207',
    locationName: 'Praia do Coqueiro',
    cancellationDeadline: DateTime.utc(2026, 12, 5, 19),
    startsAt: startsAt,
    endsAt: DateTime.utc(2026, 12, 5, 23),
    totalCents: 4000,
    slotLimit: 4,
    occupiedSlots: 2,
    status: status,
    isParticipant: isParticipant,
    onWaitlist: onWaitlist,
    participants: const [],
  );

  test('antes do início, Aberto, fora das listas: Entrar na lista', () {
    expect(inviteGameFooterState(preview(), before), InviteGameFooter.join);
  });

  test('antes do início, Confirmado, fora das listas: a espera', () {
    expect(
      inviteGameFooterState(preview(status: GameStatus.confirmed), before),
      InviteGameFooter.joinWaitlist,
    );
  });

  test('is_participant e on_waitlist em qualquer status, antes das outras '
      'linhas', () {
    for (final status in GameStatus.values) {
      for (final now in [before, after]) {
        expect(
          inviteGameFooterState(
            preview(status: status, isParticipant: true),
            now,
          ),
          InviteGameFooter.alreadyIn,
          reason: '$status, $now',
        );
        expect(
          inviteGameFooterState(preview(status: status, onWaitlist: true), now),
          InviteGameFooter.alreadyWaiting,
          reason: '$status, $now',
        );
      }
    }
  });

  test('depois do início, Aberto ou Confirmado, fora das listas', () {
    expect(
      inviteGameFooterState(preview(), after),
      InviteGameFooter.started,
    );
    expect(
      inviteGameFooterState(preview(status: GameStatus.confirmed), after),
      InviteGameFooter.started,
    );
    // No instante do início, as listas já fecharam (RN51).
    expect(
      inviteGameFooterState(preview(), startsAt),
      InviteGameFooter.started,
    );
  });

  test('Cancelado e Concluído, fora das listas', () {
    for (final now in [before, after]) {
      expect(
        inviteGameFooterState(preview(status: GameStatus.cancelled), now),
        InviteGameFooter.cancelled,
      );
      expect(
        inviteGameFooterState(preview(status: GameStatus.completed), now),
        InviteGameFooter.completed,
      );
    }
  });
}
