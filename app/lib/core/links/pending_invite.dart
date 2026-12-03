import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/presentation/auth_providers.dart';
import 'invite_links.dart';

/// O convite guardado até a pessoa chegar às abas com sessão e os termos
/// aceitos (docs/ui/telas.md, 11.1). Só em memória, nunca no aparelho (RNF07;
/// docs/arquitetura-app.md, seção 9). Sair limpa o convite.
class PendingInviteNotifier extends Notifier<InviteLink?> {
  @override
  InviteLink? build() {
    ref.listen(sessionUserIdProvider, (previous, next) {
      if (previous != null && next == null) state = null;
    });
    return null;
  }

  /// O novo substitui o anterior.
  void save(InviteLink invite) => state = invite;

  void clear() => state = null;
}

final pendingInviteProvider =
    NotifierProvider<PendingInviteNotifier, InviteLink?>(
      PendingInviteNotifier.new,
    );
