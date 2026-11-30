/// Motivos que bloqueiam a exclusão de conta (RN103), na ordem do contrato
/// (docs/contratos-api.md, `delete_account`). Só o servidor os calcula: o app
/// apenas mostra os que vierem no erro (docs/ui/telas.md, 9.6).
enum DeleteBlockReason {
  pendingCharges('pending_charges'),
  pendingReceivables('pending_receivables'),
  lastGroupAdmin('last_group_admin'),
  gameSoleAdmin('game_sole_admin'),
  gameReceiver('game_receiver'),
  unfinishedGame('unfinished_game');

  const DeleteBlockReason(this.code);

  /// O valor de `detail.reasons`.
  final String code;

  /// Os motivos conhecidos, na ordem em que o servidor os mandou.
  static List<DeleteBlockReason> fromCodes(List<String> codes) => [
    for (final code in codes)
      for (final reason in values)
        if (reason.code == code) reason,
  ];
}
