# VoleiIn: notificações

## Sobre o app

O VoleiIn é um app Android, em português do Brasil, para grupos de vôlei. Ele organiza jogos e listas de presença, calcula a divisão do valor da quadra e acompanha os pagamentos por Pix entre os participantes.

Este documento descreve as telas de **notificações**: o **sino** no topo das abas, a tela **Notificações** com o histórico, as **preferências** de notificação no Perfil e o botão de **compartilhar a lista** do jogo.

## Como as notificações funcionam

- O app avisa quando algo acontece com a pessoa: um pedido para entrar no grupo, o jogo confirmado ou cancelado, uma vaga que abriu na lista de espera, o jogo concluído com o valor a pagar, um comprovante para conferir, um pagamento recebido.
- Também há **lembretes**: 2 horas antes do prazo para cancelar sem multa, 2 horas antes do início do jogo e, para os admins, na hora de concluir o jogo. E uma **cobrança diária**, às 9h e às 20h, para quem tem valor a pagar.
- Cada aviso chega no celular (como notificação do Android) e fica guardado no **sino**. Tocar no aviso abre a tela certa: o jogo, o valor a pagar, o comprovante.
- A pessoa liga e desliga as notificações por **categoria**. Desligar só tira o aviso do celular: o sino continua guardando tudo.

## Pessoas e jogo dos exemplos

- **Vôlei de Quinta**, o grupo. **Ana** é a recebedora e admin. **Brunão** e **Fábio** jogam.
- **Jogo:** **Quadra do Sesc**, **qui, 19/11**, das **20:00 às 22:00**. A parte de cada um é **R$ 20,84**.
- As telas são vistas pelo **Fábio**.

## Regras gerais

As regras das telas anteriores continuam: só modo escuro, largura de 360 dp, tom informal com "você", botões com verbo no infinitivo, área de toque de 48 × 48 dp, fonte do sistema em 150% sem nada cortado, um botão principal por tela.

**Fontes:** Montserrat nos títulos e nomes; **Bebas Neue só nos números**; Roboto no resto.

**Componentes novos:**

- **Sino:** botão redondo de 48 à direita do título das telas das abas. Com aviso não lido, leva um ponto laranja (`primary`) de 10, com um anel na cor do fundo.
- **Linha de notificação:** à esquerda, o quadrado de ícone da categoria; no meio, o título em negrito (Montserrat 15), o texto em até 3 linhas e, embaixo, a data em letra pequena ("qui, 19/11 · 22:05"); à direita, o ponto laranja quando não lida. A linha não lida tem o fundo um tom mais claro.
- **Interruptor com linha de apoio:** o nome da categoria e, embaixo, uma frase curta do que ela inclui, com o interruptor à direita.

**Ícones das categorias** (Material Symbols): Grupos `groups`, Jogos `sports_volleyball`, Lembretes de jogo `alarm`, Conclusão e valores `request_quote`, Cobrança diária `payments`, Pagamentos `receipt_long`. Se quiser cores diferentes por categoria, use as cores de significado do app (por exemplo, coral para valores a pagar e verde-água para pagamentos recebidos).

## Fluxo entre as telas

1. Em qualquer aba, o **sino** no topo abre **Notificações**.
2. Tocar numa notificação marca como lida e abre a tela dela.
3. No **Perfil**, a linha **Notificações** abre as **preferências**.
4. No **detalhe do jogo**, o botão de **compartilhar** abre o compartilhamento do Android com a lista em texto.

---

## 1. Sino no topo das abas

O topo das quatro abas (Jogos, Grupos, Cobranças e Perfil) ganha o sino à direita do título. Exemplo na aba **Jogos**, com o ponto de não lida.

## 2. Notificações (vista pelo Fábio)

Cobre a barra inferior.

1. Barra interna com voltar, o título **Notificações** e, à direita, o botão de texto **Marcar todas como lidas**.
2. A lista, da mais nova para a mais antiga. Exemplos:
   - **não lida**, ícone de Conclusão e valores: **Quadra do Sesc · qui, 19/11** — "Jogo concluído. Sua parte: R$ 20,84." — "qui, 19/11 · 22:05";
   - **não lida**, ícone de Lembretes: **Quadra do Sesc · qui, 19/11** — "O jogo começa às 20:00." — "qui, 19/11 · 18:00";
   - lida, ícone de Jogos: **Quadra do Sesc · qui, 19/11** — "A lista encheu. O jogo está confirmado." — "ter, 17/11 · 14:32";
   - lida, ícone de Grupos: **Vôlei de Quinta** — "Sua entrada no grupo foi aprovada." — "seg, 16/11 · 09:10";
   - lida, ícone de Cobrança diária: **Valores a pagar** — "Você tem R$ 41,68 a pagar em 2 jogos." — "dom, 15/11 · 20:00".

**Vazia:** o ícone de sino grande, "Nenhuma notificação por enquanto." e "Os avisos dos seus grupos, jogos e valores aparecem aqui."

## 3. Preferências de notificação

A barra inferior aparece, com **Perfil** ativo.

1. Barra interna com voltar e o título **Notificações**.
2. A frase "Escolha o que chega no celular. O sino guarda tudo, mesmo o que estiver desligado."
3. Seis interruptores, com a linha de apoio:
   - **Grupos** — "Pedidos de entrada, respostas e saídas do grupo" (ligado);
   - **Jogos** — "Jogo confirmado, alterado ou cancelado, vaga aberta e saída da lista" (ligado);
   - **Lembretes de jogo** — "Prazo para cancelar, início do jogo e, para admins, a hora de concluir" (ligado);
   - **Conclusão e valores** — "Jogo concluído, valor a pagar, multa isentada e troca de recebedor" (ligado);
   - **Cobrança diária** — "Às 9h e às 20h, enquanto houver valor Pendente" (**desligado** no exemplo);
   - **Pagamentos** — "Comprovantes para conferir, pagamentos recebidos e mudanças no seu valor" (ligado).

**Com as notificações bloqueadas no Android:** acima da frase, um aviso em linha: "As notificações do VoleiIn estão desligadas no Android. Sem elas, os avisos ficam só no sino." e o botão de texto **Permitir notificações**.

## 4. Meu perfil, com a linha nova

A tela `profile.png`, com uma linha nova depois de **Chave Pix**: **Notificações**, com seta e sem subtítulo.

## 5. Detalhe do jogo, com compartilhar (etapa B)

A tela `game-participante.png`, com um botão redondo de **compartilhar** (`share`) na barra do topo, à esquerda do menu dos admins. Ele aparece para quem está na lista, com o jogo Aberto ou Confirmado. O compartilhamento é o do Android, sem tela própria. O texto que vai para o WhatsApp:

```
*Quadra do Sesc*
Vôlei de Quinta · qui, 19/11 · 20:00 às 22:00
3 de 12 vagas

1. Ana
2. Brunão
3. Carlinha

Lista de espera
1. Edu
```

## Imagens a produzir

| Arquivo | Tela | Etapa | Status |
|---------|------|-------|--------|
| `notifications.png` | 2. Notificações, com lidas e não lidas | A | Obrigatório |
| `profileNotifications.png` | 3. Preferências | A | Obrigatório |
| `profileNotifications-permissao.png` | 3. Preferências com o aviso de permissão | A | Opcional: aviso em linha (`design-system.md`, 7.14) |
| `notifications-vazio.png` | 2. Notificações vazia | A | Opcional: estado vazio (`design-system.md`, 7.16) |
| `games-sino.png` | 1. Topo de uma aba com o sino e o ponto | A | Opcional: segue o `design-system.md` (7.7) |
| `profile-notificacoes.png` | 4. Meu perfil com a linha nova | A | Opcional: segue `profile.png` |
| `game-compartilhar.png` | 5. Detalhe do jogo com o botão de compartilhar | B | Opcional: botão redondo como o do Maps |

Não é preciso desenhar os estados comuns (carregando, erro, sem internet, *snackbar*), nem a notificação do Android, que o sistema desenha. A etapa B não tem PNG obrigatório.
