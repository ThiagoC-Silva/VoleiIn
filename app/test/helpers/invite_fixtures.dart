import 'dart:async';

import 'package:voleiin/core/links/incoming_links.dart';
import 'package:voleiin/features/games/domain/game_invite.dart';
import 'package:voleiin/features/games/domain/game_models.dart';

// Convites dos cenários de docs/testes-referencia.md, seção 16.5, com os
// códigos do seed (docs/setup.md, seção 8).

const praiaCode = 'JogoAvulso01';
const praiaId = '00000000-0000-0000-0000-000000000207';

/// O dublê do `app_links` (docs/testes-referencia.md, seção 16.5): [launch] é
/// o link que abriu o app fechado; [open] entrega um link com o app aberto.
class FakeIncomingLinks implements IncomingLinks {
  Uri? launch;
  final _opened = StreamController<Uri>.broadcast();

  @override
  Future<Uri?> launchLink() async => launch;

  @override
  Stream<Uri> get openedLinks => _opened.stream;

  void open(Uri uri) => _opened.add(uri);
}

Uri gameLink(String code) =>
    Uri.parse('https://convite.voleiin.com.br/j/$code');

Uri groupLink(String code) =>
    Uri.parse('https://convite.voleiin.com.br/g/$code');

/// A prévia do avulso do briefing (docs/ui/referencias/fatia-8/): Praia do
/// Coqueiro, sáb 05/12 das 18:00 às 20:00, prazo 16:00, R$ 40,00 e 4 vagas,
/// com Ana e Brunão na lista. O relógio do harness (16/11/2026) está antes.
GameInvitePreview praiaPreview({
  GameStatus status = GameStatus.open,
  int slotLimit = 4,
  bool isParticipant = false,
  bool onWaitlist = false,
  List<InvitePreviewPerson>? participants,
}) {
  final people =
      participants ??
      const [
        InvitePreviewPerson(displayName: 'Ana'),
        InvitePreviewPerson(displayName: 'Brunão'),
      ];
  return GameInvitePreview(
    gameId: praiaId,
    locationName: 'Praia do Coqueiro',
    mapsUrl: 'https://maps.app.goo.gl/Coqueiro',
    cancellationDeadline: DateTime.utc(2026, 12, 5, 19),
    startsAt: DateTime.utc(2026, 12, 5, 21),
    endsAt: DateTime.utc(2026, 12, 5, 23),
    totalCents: 4000,
    slotLimit: slotLimit,
    occupiedSlots: status.isActive ? people.length : 2,
    status: status,
    isParticipant: isParticipant,
    onWaitlist: onWaitlist,
    participants: status.isActive ? people : const [],
  );
}
