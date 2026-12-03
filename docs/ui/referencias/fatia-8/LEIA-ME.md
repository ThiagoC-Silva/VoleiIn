# VoleiIn · Fatia 8 · Convites por link

Um arquivo HTML por tela, com o mesmo nome da imagem pedida no `telas-fatia-8.md`. Cada um abre no navegador do jeito que está no design, na moldura Android (380 dp de largura). Os web convites ficam no navegador do celular, e a versão de computador tem 900 px.

As fontes (Montserrat, Bebas Neue, Roboto, Roboto Mono) e os ícones (Material Symbols Rounded) vêm do Google Fonts: abra os arquivos com internet.

| Arquivo | Tela | Status |
|---------|------|--------|
| `inviteGame.html` | 1. Prévia do jogo, com Entrar na lista | Obrigatório |
| `gameInvite.html` | 2. Folha Convite do jogo, vista pela admin | Obrigatório |
| `web-convite-jogo.html` | 6. Página de convite de jogo, no celular | Obrigatório |
| `web-convite-grupo.html` | 6. Página de convite de grupo, com o código | Obrigatório |
| `inviteGame-espera.html` | 1. Prévia do jogo cheio | Opcional |
| `inviteGame-invalido.html` | 1. Convite inválido | Opcional |
| `game-convidar.html` | 5. Detalhe do jogo com o botão Convidar | Opcional |
| `login-convite.html` | 4. Login com o aviso | Opcional |
| `web-convite-outro-aparelho.html` | 6. Página fora do Android, com o aviso (no computador) | Opcional |

## Como tirar o PNG em 2x (760 px de largura, igual às outras telas)

No Chrome, abra o arquivo e:

1. Abra o DevTools (F12) e ligue o modo dispositivo (Ctrl+Shift+M; no Mac, Cmd+Shift+M).
2. Na barra do topo, escolha "Responsive" e, no menu de três pontos, mostre "Device pixel ratio"; deixe em 2.
3. Abra o menu de comandos (Ctrl+Shift+P; no Mac, Cmd+Shift+P) e rode "Capture full size screenshot".

O PNG sai com a tela inteira, incluindo as que rolam, que já aparecem com o aparelho mais alto.
