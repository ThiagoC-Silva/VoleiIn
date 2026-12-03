import 'package:freezed_annotation/freezed_annotation.dart';

import 'game_models.dart';

part 'game_invite.freezed.dart';

/// Uma pessoa da lista na prévia: só o nome e a foto (docs/contratos-api.md,
/// `preview-invite`; RN107, exceção da prévia).
@freezed
abstract class InvitePreviewPerson with _$InvitePreviewPerson {
  const factory InvitePreviewPerson({
    required String displayName,

    /// URL assinada, de curta duração. Nula sem foto.
    String? photoUrl,
  }) = _InvitePreviewPerson;
}

/// Retorno da `preview-invite` para jogo (docs/contratos-api.md, seção 8).
/// Sem o código, a chave Pix e a espera.
@freezed
abstract class GameInvitePreview with _$GameInvitePreview {
  const factory GameInvitePreview({
    required String gameId,

    /// Nulo no avulso.
    String? groupName,
    required String locationName,
    String? mapsUrl,
    required DateTime cancellationDeadline,
    required DateTime startsAt,
    required DateTime endsAt,
    required int totalCents,
    required int slotLimit,
    required int occupiedSlots,
    required GameStatus status,
    required bool isParticipant,
    required bool onWaitlist,

    /// As passagens `active`, por ordem de entrada. Vazia no jogo cancelado
    /// ou concluído.
    required List<InvitePreviewPerson> participants,
  }) = _GameInvitePreview;
}

/// O pé da prévia (docs/ui/telas.md, 11.3).
enum InviteGameFooter {
  join,
  joinWaitlist,
  alreadyIn,
  alreadyWaiting,
  started,
  cancelled,
  completed,
}

/// O pé pela resposta e pelo relógio do aparelho (U20), só para mostrar: a
/// recusa do servidor é que vale. Estar na lista ou na espera vale em
/// qualquer status, antes das outras linhas.
InviteGameFooter inviteGameFooterState(
  GameInvitePreview preview,
  DateTime now,
) {
  if (preview.isParticipant) return InviteGameFooter.alreadyIn;
  if (preview.onWaitlist) return InviteGameFooter.alreadyWaiting;
  return switch (preview.status) {
    GameStatus.cancelled => InviteGameFooter.cancelled,
    GameStatus.completed => InviteGameFooter.completed,
    // As listas fecham no início (RN51).
    _ when !now.isBefore(preview.startsAt) => InviteGameFooter.started,
    GameStatus.open => InviteGameFooter.join,
    GameStatus.confirmed => InviteGameFooter.joinWaitlist,
  };
}
