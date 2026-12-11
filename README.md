<p align="center">
  <img src="docs/ui/referencias/lancamento/logo.svg" alt="VoleiIn" width="360">
</p>

<p align="center">
  <img src="docs/ui/referencias/lancamento/icon.svg" alt="Ícone do VoleiIn" width="96">
</p>

<p align="center">
  App Android para grupos de vôlei de Parnaíba (PI): jogos, lista de presença,
  rateio, multas e acompanhamento de pagamentos por Pix.
</p>

<p align="center">
  <a href="https://github.com/ThiagoC-Silva/VoleiIn/actions/workflows/ci.yml"><img src="https://github.com/ThiagoC-Silva/VoleiIn/actions/workflows/ci.yml/badge.svg" alt="CI"></a>
</p>

---

## Problema

Nos grupos de vôlei de Parnaíba, a organização acontece toda no WhatsApp. Quem cria a partida reserva a quadra e paga por ela, seja um sinal, o valor completo na reserva ou o total ao fim das horas jogadas, e depois precisa receber dos outros a parte de cada um. A lista de presença é preenchida à mão pelos próprios participantes, numa mensagem do grupo. Na hora de pagar, o organizador cobra cada pessoa individualmente, e todos mandam os comprovantes de Pix no mesmo chat, misturados à conversa, o que obriga a procurar um por um para saber quem já pagou. As multas por falta e por desistência em cima da hora já existem nos grupos, mas também são calculadas e cobradas à mão.

## O que o app faz

- **Grupos e convites.** Cada turma tem seu grupo, e o convite é um link que abre o app.
- **Jogos e lista de presença.** Limite de vagas, lista de espera e prazo de cancelamento, sempre pelo relógio do servidor.
- **Rateio e multas.** Ao concluir o jogo, o servidor divide o valor da quadra, aplica as multas por falta e por cancelamento tardio e permite isentá-las.
- **Pagamentos por Pix.** Cada participante vê quanto deve e a quem, e o recebedor acompanha quem já pagou.
- **Comprovantes.** O comprovante enviado é lido automaticamente pela Claude API e conferido com o valor devido.
- **Notificações.** Push (FCM) para convites, conclusão do jogo, lembretes e cobranças, com preferência por categoria.

> **O app não processa pagamentos.** O Pix acontece fora dele, entre as pessoas. O VoleiIn só organiza e confere.

## Status

- **Versão:** `1.0.0+1`, em fase de lançamento (`docs/plano-lancamento.md`).
- **Distribuição:** fechada, para os testadores, pelo Firebase App Distribution. A Google Play entra depois da banca do TCC (`docs/release.md`).
- **Plataforma:** Android 10 (API 29) ou mais novo. Só o modo escuro.
- **Páginas públicas:** [Termos de Uso](https://voleiin.com.br/termos), [Política de Privacidade](https://voleiin.com.br/privacidade) e [Como excluir a conta](https://voleiin.com.br/excluir-conta).

## Tecnologias

| Camada | O que usa |
|--------|-----------|
| App | Flutter (Android), Riverpod, `go_router`, `freezed` |
| Servidor | Supabase: Postgres com RLS, Auth, Storage, Edge Functions (Deno) e Realtime |
| Tarefas agendadas | `pg_cron` e `pg_net` |
| Serviços | FCM (push), Claude API (leitura de comprovantes), Resend (e-mails), Firebase Crashlytics |
| Web | Cloudflare Pages (`web/`): páginas legais e a página de convite |
| Testes | `flutter_test`, pgTAP, Deno test e testes de integração no emulador |

A regra de negócio (rateio, multa, status, prazos) fica no servidor, em funções do Postgres. O app apenas exibe. As escolhas e os motivos estão em [`docs/adr/`](docs/adr/) e em [`docs/stacks.md`](docs/stacks.md).

## Como rodar

O projeto tem dois ambientes: o **Supabase local**, onde se desenvolve e se homologa com o app no emulador, e a **produção**. Esta seção cobre o local. O guia completo, com variáveis, segredos, seeds e problemas comuns, é o [`docs/setup.md`](docs/setup.md).

**Pré-requisitos:** Git, Flutter estável (3.47 ou superior), Android Studio com um emulador (imagem Google Play), Docker, Supabase CLI e Deno 2.x. As versões exatas estão em `docs/setup.md`, seção 3. A máquina precisa de 16 GB de RAM (seção 3.1).

```bash
git clone git@github.com:ThiagoC-Silva/VoleiIn.git && cd VoleiIn

# Configuração local: os exemplos vêm sem valores; copie e preencha com as suas chaves
cp supabase/.env.example supabase/.env
cp supabase/functions/.env.example supabase/functions/.env
cp app/env/example.json app/env/local.json

# Supabase local (com o Docker rodando)
supabase start
supabase db reset          # migrações e seed

# App (com um emulador aberto: scripts/emulator.sh 36)
cd app
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter run --dart-define-from-file=env/local.json
```

Para entrar, use um usuário do seed, como `ana@voleiin.test`. O Supabase local não envia e-mail: os códigos de acesso caem no Mailpit, em `http://127.0.0.1:54324`.

## Testes

```bash
# em app/
dart analyze               # nunca flutter analyze: o "Á" do caminho o quebra (ADR 0014)
flutter test

# na raiz
supabase test db           # pgTAP
deno test                  # Edge Functions e concorrência (veja docs/setup.md, seção 3)

# integração, com o emulador aberto
scripts/emulator.sh 36
scripts/integration-test.sh
```

O CI roda os mesmos comandos em todo pull request. Com o emulador aberto, rode **um comando pesado por vez**: a soma já derrubou a sessão gráfica por falta de memória (`docs/setup.md`, seção 3.1).

## Estrutura do repositório

```
app/          App Flutter (pacote br.com.voleiin), organizado por feature
supabase/     Migrações, seed, testes pgTAP e Edge Functions
web/          Cloudflare Pages: páginas legais e página de convite
scripts/      Emulador e testes de integração com limite de memória
specs/        Especificações do Spec Kit, uma por fatia
docs/         Requisitos, regras, contratos da API, ADRs e planos
.github/      CI, release e keepalive
```

## Documentação

Os documentos de `docs/` são a fonte da verdade do projeto, e o código os segue.

| Documento | Para quê |
|-----------|----------|
| [`requisitos.md`](docs/requisitos.md) e [`regras-negocio.md`](docs/regras-negocio.md) | O que o app faz e como as regras funcionam |
| [`modelo-dados.md`](docs/modelo-dados.md) e [`contratos-api.md`](docs/contratos-api.md) | Tabelas, enums, funções, permissões e erros |
| [`rls-matriz.md`](docs/rls-matriz.md) | Quem lê e escreve em cada tabela |
| [`arquitetura-app.md`](docs/arquitetura-app.md) e [`stacks.md`](docs/stacks.md) | Padrões do app, do servidor e as tecnologias |
| [`ui/design-system.md`](docs/ui/design-system.md) e [`ui/telas.md`](docs/ui/telas.md) | Cores, componentes e o mapa das telas |
| [`testes-referencia.md`](docs/testes-referencia.md) | Resultados esperados dos cenários de maior risco |
| [`comprovantes-ia.md`](docs/comprovantes-ia.md) | Como o comprovante é lido, normalizado e conferido |
| [`plano-implementacao.md`](docs/plano-implementacao.md) e [`plano-lancamento.md`](docs/plano-lancamento.md) | As fatias de desenvolvimento e a fase de lançamento |
| [`release.md`](docs/release.md) | Versão, chave de release, distribuição e plano de volta |
| [`rastreabilidade.md`](docs/rastreabilidade.md) | Cada requisito com regras, telas, testes e status |
| [`legal/`](docs/legal/) | Termos de Uso e Política de Privacidade |

## Como o projeto é feito

O desenvolvimento é dividido em fatias, e cada fatia segue a mesma ordem: documentação, testes que falham, código e validação no emulador e no celular. O projeto é desenvolvido com apoio do Claude Code, sob regras escritas: o agente nunca escreve direto em tabela de regra, nunca usa ponto flutuante para dinheiro e nunca aplica migração na produção sem o ensaio. O ciclo completo está em [`docs/trabalho-com-agente.md`](docs/trabalho-com-agente.md), e as instruções do agente, em [`CLAUDE.md`](CLAUDE.md).

## Contexto acadêmico

O VoleiIn é o Trabalho de Conclusão de Curso (modalidade Relatório Técnico de Software) do curso de Tecnologia em Análise e Desenvolvimento de Sistemas do IFPI, Campus Parnaíba. Os rascunhos do relatório ficam em [`docs/tcc/`](docs/tcc/).

## Licença

Ainda não definida. Até lá, o código está visível, mas todos os direitos ficam reservados ao autor.

## Contato

[contato@voleiin.com.br](mailto:contato@voleiin.com.br)
