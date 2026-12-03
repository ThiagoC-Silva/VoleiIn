import 'package:flutter_test/flutter_test.dart';
import 'package:voleiin/core/links/invite_links.dart';

/// Cenários U18 e U19 (a parte de `inviteLink`) de docs/testes-referencia.md,
/// seção 16.5 (docs/ui/telas.md, 11.1).
void main() {
  group('U18: parseInviteUri', () {
    InviteLink? parse(String link) => parseInviteUri(Uri.parse(link));

    test('link de jogo', () {
      expect(
        parse('https://convite.voleiin.com.br/j/JogoAvulso01'),
        const InviteLink(InviteKind.game, 'JogoAvulso01'),
      );
    });

    test('link de grupo, com a barra no fim', () {
      expect(
        parse('https://convite.voleiin.com.br/g/VoleiQuinta1/'),
        const InviteLink(InviteKind.group, 'VoleiQuinta1'),
      );
    });

    test('nulo nos quatro seguintes', () {
      expect(parse('http://convite.voleiin.com.br/j/JogoAvulso01'), isNull);
      expect(parse('https://outro.com.br/j/JogoAvulso01'), isNull);
      expect(parse('https://convite.voleiin.com.br/x/JogoAvulso01'), isNull);
      expect(parse('https://convite.voleiin.com.br/j/'), isNull);
    });

    test('o formato do código é conferido pela tela', () {
      expect(
        parse('https://convite.voleiin.com.br/j/abc'),
        const InviteLink(InviteKind.game, 'abc'),
      );
    });
  });

  group('U19: inviteLink', () {
    test('jogo', () {
      expect(
        inviteLink(InviteKind.game, 'JogoAvulso01'),
        'https://convite.voleiin.com.br/j/JogoAvulso01',
      );
    });

    test('grupo', () {
      expect(
        inviteLink(InviteKind.group, 'VoleiQuinta1'),
        'https://convite.voleiin.com.br/g/VoleiQuinta1',
      );
    });
  });
}
