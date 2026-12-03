/// Os links de convite (docs/ui/telas.md, 11.1; ADR 0008): iguais em todos os
/// ambientes (docs/stacks.md, 8.1). A base não é texto de interface nem
/// segredo.
const inviteHost = 'convite.voleiin.com.br';
const inviteBaseUrl = 'https://$inviteHost';

/// O tipo do convite: o primeiro segmento do caminho.
enum InviteKind {
  group('g'),
  game('j');

  const InviteKind(this.segment);

  final String segment;
}

/// Um convite lido do link: o tipo e o código, como vieram.
class InviteLink {
  const InviteLink(this.kind, this.code);

  final InviteKind kind;
  final String code;

  /// A rota do app: `/g/:code` ou `/j/:code`.
  String get location => '/${kind.segment}/${Uri.encodeComponent(code)}';

  @override
  bool operator ==(Object other) =>
      other is InviteLink && other.kind == kind && other.code == code;

  @override
  int get hashCode => Object.hash(kind, code);

  @override
  String toString() => 'InviteLink(${kind.name}, $code)';
}

/// Lê o link (U18): só `https`, o host do convite e `/g/<segmento>` ou
/// `/j/<segmento>`, com ou sem a barra no fim. O segmento vai como está: a
/// tela confere o formato (telas.md, 6.3). Qualquer outro link é nulo.
InviteLink? parseInviteUri(Uri uri) {
  if (uri.scheme != 'https' || uri.host != inviteHost) return null;
  final segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();
  if (segments.length != 2) return null;
  for (final kind in InviteKind.values) {
    if (segments[0] == kind.segment) return InviteLink(kind, segments[1]);
  }
  return null;
}

/// O link completo, com o `https://` (U19).
String inviteLink(InviteKind kind, String code) =>
    '$inviteBaseUrl/${kind.segment}/$code';

/// O link sem o `https://`, como a sheet mostra (telas.md, 11.4).
String inviteLinkWithoutScheme(InviteKind kind, String code) =>
    '$inviteHost/${kind.segment}/$code';

final _inviteCodeFormat = RegExp(r'^[0-9A-Za-z]{12}$');

/// Se o código tem o formato do banco: 12 letras ou números (RN11; telas.md,
/// 6.3). Só para a tela não chamar o servidor à toa.
bool isInviteCodeFormat(String code) => _inviteCodeFormat.hasMatch(code);
