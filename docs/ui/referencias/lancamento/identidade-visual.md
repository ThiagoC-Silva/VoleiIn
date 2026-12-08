# VoleiIn: ícone, notificação e logo

> Briefing da sessão L1 (08/12/2026), para o responsável desenhar (D2 e D16, `plano-lancamento.md`, seção 3). Os arquivos entregues ficam nesta pasta: entregues em 08/12/2026, como vetores (seção "Entregue").

## Sobre o app

O VoleiIn é um app Android, em português do Brasil, para grupos de vôlei de Parnaíba (PI). Ele organiza jogos e listas de presença, divide o valor da quadra e acompanha os pagamentos por Pix entre os participantes. O app só tem o modo escuro: fundo azul-marinho e o amarelo como cor de ação (`design-system.md`, seção 3).

## Cores

| Uso | Hex |
|-----|-----|
| Fundo (`background`) | `#0F1833` |
| Superfície (`surface`) | `#192853` |
| Amarelo de ação (`primary`) | `#FFE14F` |
| Texto principal (`onSurface`) | `#ECF4F7` |

Use só estas, com transparência se precisar. Fica de fora o vermelho `destructive`, que no app é só de ação destrutiva.

## O que entregar

| # | Arquivo | Tamanho | Conteúdo | Obrigatório |
|---|---------|---------|----------|-------------|
| 1 | `icon-foreground.png` | 1024 × 1024, fundo transparente | Só o símbolo, colorido, **dentro do círculo central de 66% (676 px de diâmetro)**. O Android corta o ícone em círculo, quadrado arredondado ou gota, conforme o aparelho; o que passar do círculo central pode sumir | Sim |
| 2 | `icon-background.png` | 1024 × 1024, sem transparência | O fundo do ícone, a cor `#0F1833` lisa ou com um detalhe discreto que aguente ser cortado em qualquer forma. Se for só a cor lisa, basta dizer: o agente usa a cor | Sim (ou só a cor) |
| 3 | `icon-monochrome.png` | 1024 × 1024, fundo transparente | O mesmo símbolo do item 1, numa cor só (branco), sem degradê, na mesma área. O Android 13 ou mais novo o pinta com as cores do tema do aparelho, quando a pessoa liga os ícones temáticos | Sim |
| 4 | `icon-full.png` | 1024 × 1024, sem transparência | O ícone completo, frente sobre fundo, como aparece num aparelho antigo (quadrado, sem corte). Serve de referência e para gerar o ícone dos Androids sem ícone adaptativo | Sim |
| 5 | `notification-icon.png` | 96 × 96, fundo transparente | **Só a silhueta, em branco puro (#FFFFFF), sem cor e sem degradê.** O Android desenha esse ícone na barra de status e pinta tudo o que não é transparente de uma cor só: um ícone colorido vira um quadrado branco. Traço grosso: na barra de status ele aparece com 24 dp. Pode ser uma versão simplificada do símbolo | Sim |
| 6 | `logo-horizontal.png` (ou `.svg`) | Até 1200 px de largura, fundo transparente | O logo para o topo do login, do cadastro e das páginas de `voleiin.com.br` e do convite, no lugar do texto `VoleiIn` (`design-system.md`, 7.17). Desenho livre (D16): símbolo e nome, ou só o nome. Precisa ser legível sobre `#0F1833`, com 160 a 200 dp de largura na tela | Sim |
| 7 | `store-icon.png` | 512 × 512, PNG de 32 bits | Ícone da página da Google Play. A Play aplica os cantos arredondados e a sombra: entregue quadrado, sem cantos | Só na fase da Play |
| 8 | `store-feature.png` | 1024 × 500, JPEG ou PNG de 24 bits, sem transparência | Gráfico de destaque da Play, que aparece no topo da página do app. O nome e o símbolo, sem texto pequeno: a Play pode sobrepor botões nas bordas | Só na fase da Play |

**Uma regra para todos:** o símbolo é o mesmo nos itens 1, 3, 4, 5 e 7 (simplificado no 5). Nada de texto dentro do ícone: em 48 dp, ele não se lê.

## Tela de abertura

Não há arquivo para desenhar. O Android 12 ou mais novo mostra, entre o toque no ícone e a primeira tela, o ícone do app (item 1, recortado em círculo) sobre uma cor de fundo. O agente usa `#0F1833`, para não aparecer o branco padrão antes do app, que só tem o modo escuro (ADR 0013). Se quiser outro desenho nessa tela, entregue `splash.png` (1152 × 1152, transparente, com o símbolo dentro do círculo central de 768 px), e o agente o usa no lugar do ícone.

## Como conferir antes de entregar

- **Ícone:** reduza o `icon-full.png` para 48 × 48 e veja se o símbolo ainda se reconhece. Recorte em círculo e veja se nada importante sumiu.
- **Notificação:** ponha o `notification-icon.png` sobre um fundo cinza: ele deve ser só uma forma branca.
- **Logo:** veja sobre `#0F1833` e em 160 px de largura.
- Uma pré-visualização das formas do ícone adaptativo: o Android Studio (**Image Asset**) ou um site de pré-visualização de ícone adaptativo.

## Entregue (08/12/2026)

O responsável entregou dois vetores, no lugar dos oito PNGs: `icon.svg` (1024 × 1024, o monograma "Vi" com a bola no pingo do i, sobre um quadrado arredondado `#192853`) e `logo.svg` (1532 × 656, "VoleiIn" com a bola no lugar do "o", sobre um retângulo `#192853`). Só as cores da tabela acima, sem texto vivo, imagem embutida, filtro ou degradê. Os nomes originais, com acento e travessão, foram trocados por `icon.svg` e `logo.svg` (ADR 0014).

**Validação do agente**, com o `resvg`:

- **Ícone adaptativo:** recortado em círculo e em quadrado arredondado, nada some. O ponto mais distante do centro (a ponta de cima, à esquerda, do V) fica a 341 px dele, dentro da área segura com a margem do `flutter_launcher_icons` (`adaptive_icon_foreground_inset`). A margem fica entre 8 e 16, escolhida na L2 pela prévia.
- **Em 48 px:** o "Vi" se lê, e a bola vira o pingo amarelo do i.
- **Monocromático:** sai do próprio vetor, com as partes claras em branco e o azul vazado. A bola mantém as costuras.
- **Fundo do ícone:** `#192853` (`surface`), não o `#0F1833`. A cor é da paleta e destaca o ícone sobre o fundo do app e da tela de abertura.
- **Logo:** legível em 160 px sobre `#0F1833`.

**O que o agente gera na L2, a partir dos vetores** (`scripts/brand-assets.mjs`, sem mudar o desenho; rodar de novo quando o desenho mudar, e depois `dart run flutter_launcher_icons` em `app/`):

| Item do briefing | Como sai |
|------------------|----------|
| 1 `icon-foreground` | O `icon.svg` sem o quadrado de fundo |
| 2 `icon-background` | Cor lisa `#192853` |
| 3 `icon-monochrome` | O símbolo em branco, com o azul vazado |
| 4 `icon-full` | O ícone sobre o quadrado inteiro, sem os cantos arredondados: o Android antigo e a Play aplicam os próprios cantos |
| 5 `notification-icon` | A silhueta branca do "Vi", com a bola como um círculo cheio. Em 24 dp as costuras viram ruído; é a versão simplificada que o item 5 permite |
| 6 `logo-horizontal` | O `logo.svg` sem o retângulo de fundo, recortado no desenho |
| 7 `store-icon` e 8 `store-feature` | Na L6: o item 4 em 512 px e o logo centrado sobre `#0F1833` em 1024 × 500 |

## Onde cada um vai (para o agente, na sessão L2)

| Arquivo | Destino |
|---------|---------|
| 1 a 4 | `mipmap-*` e `mipmap-anydpi-v26/ic_launcher.xml` (ícone adaptativo com `monochrome`), gerados pelo `flutter_launcher_icons` (`arquitetura-app.md`, seção 3) |
| 5 | `drawable-*/ic_notification.png`, no `default_notification_icon` do manifesto (push do FCM com o app fechado) e no `AndroidInitializationSettings` do `flutter_local_notifications` (hoje `@mipmap/ic_launcher`, em `app/lib/core/push/push_messaging.dart`), com a cor `#FFE14F` no `default_notification_color` |
| 6 | `app/assets/images/` e `web/`, com o widget do logo no lugar do texto (`design-system.md`, 7.17; `telas.md`, 11.6) |
| 7 e 8 | Ficam nesta pasta até a sessão L6, citados no `docs/play-store.md` |
| Tela de abertura | `windowSplashScreenBackground` `#0F1833` nos estilos do Android (`values-v31/styles.xml`) e o fundo do `launch_background.xml` dos Androids antigos |
