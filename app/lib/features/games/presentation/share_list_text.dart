import '../../../core/format/date_time.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/game_models.dart';

/// O texto da lista compartilhada (RF100; docs/copy.md, 11.5; U17): local em
/// negrito, grupo, data e horário, as vagas, a lista `active` e a espera,
/// cada uma por ordem de entrada (RN52), com uma linha em branco entre os
/// blocos e nenhuma no fim. As vagas são as mesmas do anel do detalhe.
String buildShareListText(AppLocalizations l10n, GameDetail game) {
  final date = formatShortDate(game.startsAt);
  final start = formatTime(game.startsAt);
  final end = formatTime(game.endsAt);
  final group = game.groupName;
  final participants =
      game.participants
          .where((p) => p.status == ParticipantStatus.active)
          .toList()
        ..sort((a, b) => a.joinedAt.compareTo(b.joinedAt));
  final waitlist = game.orderedWaitlist;

  final lines = [
    l10n.shareListHeader(game.locationName),
    group == null
        ? l10n.shareListWhenNoGroup(date, start, end)
        : l10n.shareListWhen(group, date, start, end),
    l10n.shareListSlots(game.occupiedSlots, game.slotLimit),
    '',
    for (var i = 0; i < participants.length; i++)
      l10n.shareListItem(i + 1, participants[i].displayName),
    if (waitlist.isNotEmpty) ...[
      '',
      l10n.shareListWaitlist,
      for (var i = 0; i < waitlist.length; i++)
        l10n.shareListItem(i + 1, waitlist[i].displayName),
    ],
  ];
  return lines.join('\n');
}
