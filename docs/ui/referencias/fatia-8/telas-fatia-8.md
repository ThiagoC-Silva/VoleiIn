# VoleiIn: convites por link

## Sobre o app

O VoleiIn é um app Android, em português do Brasil, para grupos de vôlei. Ele organiza jogos e listas de presença, calcula a divisão do valor da quadra e acompanha os pagamentos por Pix entre os participantes.

Este documento descreve as telas dos **convites por link**: a **prévia do jogo** que abre quando alguém toca no link do convite, a folha **Convite do jogo**, de onde o link é compartilhado, o aviso no **login** quando a pessoa ainda não entrou na conta e a **página de convite**, no navegador, para quem ainda não tem o app.

## Como os convites funcionam

- Cada jogo tem um link de convite, como `convite.voleiin.com.br/j/JogoAvulso01`. Quem está na lista compartilha o link no WhatsApp, e quem recebe pode entrar na lista mesmo sem ser do grupo. O admin do jogo pode gerar um link novo, e o antigo deixa de funcionar.
- O grupo também tem link, `convite.voleiin.com.br/g/VoleiQuinta1`. Ele abre a tela de entrar no grupo que já existe, direto na prévia do grupo.
- Com o app instalado, o link abre o app direto. Sem o app, abre a **página de convite** no navegador, com o botão da Google Play.
- Se a pessoa ainda não entrou na conta, o app guarda o convite, mostra o login com um aviso e, depois do login, abre o convite.

## Pessoas e jogo dos exemplos

- **Jogo avulso** (sem grupo) da **Ana**, que é a recebedora e admin: **Praia do Coqueiro**, **sáb, 05/12**, das **18:00 às 20:00**, prazo para cancelar **sáb, 05/12, 16:00**, **R$ 40,00** e **4 vagas**. Na lista: **Ana** e **Brunão** (2 de 4), estimativa de **R$ 10,00** por pessoa.
- A prévia é vista pelo **Diego**, que recebeu o link e não está no jogo. A folha do convite é vista pela **Ana**.

## Regras gerais

As regras das telas anteriores continuam: só modo escuro, largura de 360 dp, tom informal com "você", botões com verbo no infinitivo, área de toque de 48 × 48 dp, fonte do sistema em 150% sem nada cortado, um botão principal por tela.

**Fontes:** Montserrat nos títulos e nomes; **Bebas Neue só nos números**; Roboto no resto. **O link e o código nunca vão em Bebas Neue**, que só tem maiúsculas: o código diferencia maiúsculas de minúsculas.

**Nada de componente novo:** as telas usam o topo colorido, o trio de números, as linhas de pessoa, o aviso em linha, o estado vazio e a folha (sheet) já desenhados nas fatias 3 e 4.

## Fluxo entre as telas

1. No WhatsApp, a pessoa toca no link do jogo. Com o app e com login, abre a **prévia do jogo** (1).
2. Na prévia, **Entrar na lista** coloca a pessoa na lista e abre o detalhe do jogo, que já existe.
3. Sem login, o app abre o **login com o aviso** (4) e, depois de entrar, a prévia.
4. No detalhe do jogo, quem está na lista toca no botão **Convidar** (5) e abre a folha **Convite do jogo** (2).
5. Sem o app, o link abre a **página de convite** (6) no navegador.

---

## 1. Prévia do jogo (vista pelo Diego)

Cobre a barra inferior.

1. Barra interna com voltar e o título **Convite para jogo**.
2. **Topo colorido**, igual ao do detalhe do jogo Aberto: a pílula **Avulso**, "sáb, 05/12", o horário "18:00 – 20:00" em números grandes, "Praia do Coqueiro", a pílula **Aberto** e o anel das vagas. À direita, o botão redondo do mapa.
3. **Trio de números:** **Vagas** "2/4" ("2 livres"), **Por pessoa** "R$ 10,00" ("estimativa") e **Prazo** "sáb, 05/12, 16:00".
4. **Lista · 2 de 4**, numerada: "1. Ana" e "2. Brunão", com os avatares. As linhas não são tocáveis, e não há selos.
5. **Pé fixo:** o botão principal **Entrar na lista**.

**Outros pés da mesma tela** (opcionais):

- **Jogo cheio:** a frase "A lista está cheia. Na espera, você é avisado quando abrir uma vaga." e o botão principal **Entrar na lista de espera**. O topo fica na cor do Confirmado.
- **Já está na lista:** "Você já está na lista deste jogo." e o botão principal **Abrir o jogo**.
- **Depois do início:** aviso em linha com cadeado, "O jogo já começou, e as listas fecharam.", sem botão.
- **Cancelado:** topo cinza, sem a lista, e "Este jogo foi cancelado.", sem botão.

**Convite inválido** (o link foi trocado pelo admin): estado vazio com o ícone de link cortado (`link_off`), o título **Convite inválido**, a frase "Este link não vale mais. Peça um novo a quem está na lista do jogo." e o botão de contorno **Ir para os jogos**.

## 2. Folha Convite do jogo (vista pela Ana)

Folha sobre o detalhe do jogo.

1. Título **Convite do jogo**.
2. A frase "Quem tiver o link pode entrar na lista enquanto houver vaga." (num jogo de grupo, acrescenta "mesmo sem ser do grupo").
3. O link em destaque, em Roboto negrito 16, sem o `https://`: **convite.voleiin.com.br/j/JogoAvulso01**.
4. Botão principal **Compartilhar**.
5. Botão de contorno **Copiar link**.
6. Só para a admin: o botão de texto **Gerar novo link**, em tom destrutivo (coral).

**Confirmação de Gerar novo link:** "Gerar um novo link?", "O link atual deixa de funcionar. Quem já entrou continua na lista e na espera." e o botão destrutivo **Gerar novo link**.

O texto que vai para o WhatsApp, pelo compartilhamento do Android:

```
Vôlei em Praia do Coqueiro, sáb, 05/12, das 18:00 às 20:00. Entre na lista pelo VoleiIn: https://convite.voleiin.com.br/j/JogoAvulso01
```

## 3. Prévia do grupo pelo link

A tela **Entrar com código** da fatia 3 (`groupsJoin`), aberta direto na prévia do grupo. Não precisa de desenho novo.

## 4. Login com o convite guardado

A tela de login de sempre (`login.png`), com um aviso em linha no topo, acima do logo: ícone de link e "Entre ou crie uma conta para abrir o convite."

## 5. Detalhe do jogo, com o botão Convidar

A tela `game-participante.png`, com um botão redondo **Convidar** (`person_add`) na barra do topo, à esquerda do botão de compartilhar a lista. Ele aparece para quem está na lista e para os admins, com o jogo Aberto ou Confirmado e antes do início.

## 6. Página de convite (no navegador do celular)

Página web, fora do app, com as cores e as fontes do app, no modo escuro. Numa coluna central de até 420 px, também funciona no computador.

**Convite de jogo:**

1. O logo **VoleiIn**, em texto.
2. O título "Chegou um convite para um jogo de vôlei".
3. "O VoleiIn organiza os jogos, a lista de presença e a divisão do valor da quadra do seu grupo."
4. Botão principal **Baixar na Google Play**.
5. "Depois de instalar, toque de novo no link do convite para abrir no app."

O convite de jogo **não mostra o código**: no app não há onde digitá-lo.

**Convite de grupo:** o título "Chegou um convite para um grupo de vôlei", os itens 3 a 5 e, embaixo, "Ou, no app, toque em Grupos, depois em Entrar com código, e use este código:", o código **VoleiQuinta1** em destaque e o botão de contorno **Copiar código**.

**Fora do Android** (iPhone ou computador): um aviso em linha no topo, "Por enquanto, o VoleiIn só está disponível para Android." O resto continua igual.

## Imagens a produzir

| Arquivo | Tela | Status |
|---------|------|--------|
| `inviteGame.png` | 1. Prévia do jogo, com **Entrar na lista** | Obrigatório |
| `gameInvite.png` | 2. Folha Convite do jogo, vista pela admin | Obrigatório |
| `web-convite-jogo.png` | 6. Página de convite de jogo, no celular | Obrigatório |
| `web-convite-grupo.png` | 6. Página de convite de grupo, com o código | Obrigatório |
| `inviteGame-espera.png` | 1. Prévia do jogo cheio | Opcional: muda só o pé e a cor do topo |
| `inviteGame-invalido.png` | 1. Convite inválido | Opcional: estado vazio (`design-system.md`, 7.16) |
| `game-convidar.png` | 5. Detalhe do jogo com o botão Convidar | Opcional: botão redondo como o de compartilhar |
| `login-convite.png` | 4. Login com o aviso | Opcional: aviso em linha (`design-system.md`, 7.14) |
| `web-convite-outro-aparelho.png` | 6. Página fora do Android, com o aviso | Opcional: aviso em linha |

Não é preciso desenhar os estados comuns (carregando, erro, sem internet, *snackbar*), a confirmação de Gerar novo link (diálogo padrão), a prévia do grupo (fatia 3) nem o compartilhamento do Android.
