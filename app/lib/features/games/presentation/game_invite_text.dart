import '../../../core/format/date_time.dart';
import '../../../core/links/invite_links.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/game_models.dart';

/// O texto do compartilhamento do convite do jogo (docs/copy.md, 12.3; U19):
/// o local, a data, o horário e o link completo, no fim, para o WhatsApp
/// mostrar a prévia do endereço.
String buildGameInviteShareText(
  AppLocalizations l10n,
  GameDetail game,
  String code,
) => l10n.gameInviteShareText(
  game.locationName,
  formatShortDate(game.startsAt),
  formatTime(game.startsAt),
  formatTime(game.endsAt),
  inviteLink(InviteKind.game, code),
);
