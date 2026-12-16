# Guia de Ambiente

> Decisões de 09/11/2026. Base: `stacks.md` (seções 4, 5, 8 e 10), `requisitos-nao-funcionais.md` (seções 2, 3 e 8) e as lições do projeto anterior (VoleiIn v0).
> Objetivo: uma máquina limpa chega ao app rodando no emulador, falando com o Supabase local, em menos de 30 minutos.
> Alguns comandos só passam a funcionar depois da fatia 1, que cria `app/`, `supabase/config.toml` e as migrações.

## 1. Ambientes

São dois. Não há projeto remoto de homologação: o **Supabase local faz esse papel**.

| Ambiente | Supabase | App | Para quê |
|----------|----------|-----|----------|
| **Local** (desenvolvimento e homologação) | `supabase start`, na máquina | Build de debug no **emulador** | Escrever código, rodar os testes, conferir os fluxos de ponta a ponta |
| **Produção** | Projeto `VoleiIn`, ref `zmokpmovphikmobynssy`, `sa-east-1` | Build de release: Firebase App Distribution no teste fechado, Google Play a partir de janeiro de 2027 (`release.md`) | Uso real da turma |

- **Um app só.** O pacote é sempre `br.com.voleiin`. O ambiente é escolhido no build, por `--dart-define-from-file`, e não há *flavors*. Por isso o build de teste e o de produção não ficam instalados juntos: a homologação é testada no emulador, e o celular de verdade fica com o app da loja.
- **Até a limpeza da sessão L3 do lançamento** (`plano-lancamento.md`, 5.5), a produção só tem contas de teste e pode receber experimentos (Resend, Google, App Links, push real). **Depois dela**, a produção tem os dados dos testadores, e toda migração passa pelo ensaio da seção 9.2.
- O projeto `VoleiIn` veio do v0. Ele é limpo na fatia 1 (seção 9.3).

## 2. Organização do repositório

```
app/                  # app Flutter (pacote br.com.voleiin)
  env/                # variáveis por ambiente (só o example.json vai para o Git)
supabase/
  config.toml
  migrations/         # schema versionado
  seed.sql            # dados de desenvolvimento (seção 8)
  tests/database/     # testes pgTAP (*.test.sql)
  functions/          # Edge Functions em Deno
    _shared/          # código comum
    _tests/           # testes contra o Supabase de pé: Storage (fatia 2) e concorrência (Deno)
  templates/          # e-mails do Supabase Auth
web/                  # Cloudflare Pages: página de convite (fatia 8) e textos legais (lançamento)
docs/
specs/                # especificações do Spec Kit, uma por fatia
scripts/              # emulador e testes de integração com limite de memória (seção 3.1)
.github/workflows/    # CI e deploy
```

## 3. Pré-requisitos

| Ferramenta | Versão | Para quê | Instalação |
|------------|--------|----------|------------|
| Git e GitHub CLI (`gh`) | Atual | Repositório e PRs | Gerenciador de pacotes do sistema |
| Flutter (com Dart) | Estável, 3.47 ou superior (Dart 3.13) | App | `snap install flutter --classic` |
| Android Studio | Atual | SDK do Android, emuladores e `keytool` | Site oficial |
| Docker | Atual | Supabase local | Gerenciador de pacotes; o usuário precisa estar no grupo `docker` |
| Supabase CLI | 2.122.1, a mesma fixada no CI (`supabase/setup-cli`, decisão de 16/11/2026). Para atualizar, troque as duas juntas, num PR próprio, com o CI verde | Banco local, migrações, testes pgTAP, Edge Functions | Pacote `.deb` das *releases* do GitHub |
| Deno | 2.x | Testes das Edge Functions e de concorrência | `curl -fsSL https://deno.land/install.sh \| sh` |
| `uv` e Spec Kit | `uv` atual; `specify-cli` 1.4 ou superior | Especificação de cada fatia | `curl -LsSf https://astral.sh/uv/install.sh \| sh`; `uv tool install specify-cli --from git+https://github.com/github/spec-kit.git` |
| Firebase CLI e FlutterFire CLI | Atual | Configurar o FCM (fatia 7) | `npm install -g firebase-tools` (ou o binário oficial); `dart pub global activate flutterfire_cli` |

**Emuladores (AVD):** dois, ambos com imagem **Google Play** (exigida pelo login com Google e pelo push):
- `voleiin_api29`: API 29 (Android 10), a versão mínima (RNF01);
- `voleiin_api36`: API 36, a versão alvo (RNF02).

Criação pela linha de comando, com o `sdkmanager` e o `avdmanager` do `cmdline-tools`:

```bash
sdkmanager "system-images;android-29;google_apis_playstore;x86_64" "system-images;android-36;google_apis_playstore;x86_64"
avdmanager create avd -n voleiin_api29 -k "system-images;android-29;google_apis_playstore;x86_64" -d pixel_4
avdmanager create avd -n voleiin_api36 -k "system-images;android-36;google_apis_playstore;x86_64" -d pixel_7
```

Os testes de integração rodam com um emulador aberto e o Supabase local de pé, sempre pelos scripts da seção 3.1:

```bash
scripts/emulator.sh 36            # ou 29; espera o boot terminar
scripts/integration-test.sh       # todos; ou um arquivo: scripts/integration-test.sh integration_test/account_flow_test.dart
```

Os fluxos de comprovante (L24 e L25, `receipts_flow_test.dart`) e os da fatia 7 precisam, num terminal à parte, de `scripts/functions-serve-stub.sh`: ele sobe o dublê da Claude API (`supabase/functions/_tests/claude_stub.ts`, na porta 54399), o dublê do FCM (`supabase/functions/_tests/fcm_stub.ts`, na porta 54398) e o `supabase functions serve` com `ANTHROPIC_BASE_URL`, `FCM_BASE_URL` e `GOOGLE_TOKEN_URL` apontando para eles, uma conta de serviço falsa gerada na hora e a `INTERNAL_FUNCTION_KEY` local, sem ler o `supabase/functions/.env`. Nenhuma chave real entra, nada gasta crédito e nenhum push sai para um celular. Com ele de pé, `FCM_STUB_URL=http://127.0.0.1:54398` liga o SP06 no `deno test`; o CI faz o mesmo. Cada fluxo roda logo depois de um `supabase db reset`, que não derruba o `functions serve`.

### 3.1 Memória

**Máquina mínima:** 16 GB de RAM. Recomendado ter 8 GB de swap (abaixo).

Em 13/11/2026, numa máquina de 16 GB com 2 GB de swap, a sessão gráfica caiu inteira no meio dos testes de integração. Em 16/11/2026 caiu de novo, já com o heap do Gradle em 3 GB, durante builds do Flutter com o Supabase local de pé; daí o corte para 2 GB e o desligamento do Realtime e do Studio. O `systemd-oomd` (ligado por padrão no Ubuntu) encerra o grupo de processos que mais disputa memória quando a pressão passa de 50% por 20 segundos, e escolheu o GNOME Shell. Rodavam juntos o emulador, o build do Gradle (com os 8 GB de heap do modelo do Flutter), os testes de unidade, o Supabase local e os navegadores. Nenhum deles sozinho derruba a máquina; a soma, sim.

O padrão do projeto, já no repositório e válido em qualquer máquina:

| Item | Configuração | Onde | Memória |
|------|--------------|------|---------|
| Build do Gradle | heap de 2 GB, metaspace de 512 MB, Kotlin dentro do Gradle (sem segundo daemon), daemon sai após 10 min parado | `app/android/gradle.properties` | até ~3 GB, só durante o build |
| Emulador | 2 GB de RAM, GPU por software, sem snapshot; um por vez | `scripts/emulator.sh` | ~3 GB |
| Supabase local | `analytics` (leva junto o `vector`) e `studio` desligados; `realtime` religado em 17/11/2026, porque o detalhe do jogo assina a lista (L17); `edge_runtime` e `local_smtp` (códigos de confirmação) ficam ligados | `supabase/config.toml` | ~0,7 GB |
| Testes de integração | só começam com 4,5 GB livres e sem testes de unidade rodando | `scripts/integration-test.sh` | — |

**A regra:** com o emulador aberto, **um comando pesado por vez**. Não rode `flutter test`, `supabase test db`, `deno test` ou outro build enquanto o teste de integração compila ou roda. Antes de abrir o emulador, feche abas e navegadores que não estiver usando. Os scripts conferem a memória disponível e param com uma mensagem quando falta folga. `VOLEIIN_SKIP_MEMORY_CHECK=1` pula a conferência.

**Swap (uma vez por máquina, com `sudo`).** Com 2 GB de swap, a memória chega ao limite sem margem. Com 8 GB, o sistema tira da RAM o que está parado (abas, containers ociosos) antes de o oomd agir:

```bash
swapon --show                      # tamanho atual
sudo swapoff /swapfile
sudo fallocate -l 8G /swapfile
sudo chmod 600 /swapfile && sudo mkswap /swapfile && sudo swapon /swapfile
```

O `/swapfile` já costuma estar no `/etc/fstab` do Ubuntu; se não estiver, acrescente `/swapfile none swap sw 0 0`. Não desligue o `systemd-oomd`: sem ele, a máquina tende a congelar em vez de fechar a sessão.

**Caminho com acento.** O projeto pode ficar em "Área de trabalho", mas o `flutter analyze` quebra com `FormatException` quando o caminho tem acento. **Use sempre `dart analyze`**, que faz a mesma análise e funciona em qualquer caminho. O CI também usa `dart analyze`.

## 4. Primeira execução

```bash
# 1. Repositório
git clone <url-do-repositório> && cd VoleiIn

# 2. Segredos locais (seção 5): copiar os exemplos e preencher
cp supabase/.env.example supabase/.env
cp supabase/functions/.env.example supabase/functions/.env
cp app/env/example.json app/env/local.json

# 3. Supabase local (Docker rodando)
supabase start          # mostra a URL e a chave pública (publishable)
supabase db reset       # recria o banco com as migrações e o seed

# 4. App
cd app
flutter pub get
dart run build_runner build --delete-conflicting-outputs   # freezed e json_serializable
flutter run --dart-define-from-file=env/local.json         # com um emulador aberto
```

Para entrar no app, use um usuário do seed (seção 8), por exemplo `ana@voleiin.test`.

**Endereço do Supabase no emulador.** Dentro do emulador, `127.0.0.1` é o próprio emulador. O computador é visto como `10.0.2.2`. Por isso o `env/local.json` usa `SUPABASE_URL=http://10.0.2.2:54321`, que não muda com a rede.

**E-mails no local.** O Supabase local não envia e-mail de verdade: todos caem no Mailpit, em `http://127.0.0.1:54324`.

## 5. Variáveis e segredos

Nenhum segredo vai para o Git. Os arquivos locais abaixo estão no `.gitignore`, e cada um tem um `example` versionado, com os nomes e sem os valores.

### 5.1 App (`--dart-define-from-file`)

| Variável | Local (`app/env/local.json`) | Produção (`app/env/prod.json`) | É segredo? |
|----------|------------------------------|--------------------------------|------------|
| `SUPABASE_URL` | `http://10.0.2.2:54321` | `https://zmokpmovphikmobynssy.supabase.co` | Não |
| `SUPABASE_PUBLISHABLE_KEY` | Chave `publishable` de `supabase status` | `supabase projects api-keys --project-ref zmokpmovphikmobynssy`, a de tipo `publishable` | Não |
| `GOOGLE_WEB_CLIENT_ID` | ID do cliente web do Google (seção 6) | O mesmo | Não |

O app lê com `String.fromEnvironment` e para logo na abertura com uma mensagem clara se alguma faltar. **No app só entram identificadores públicos.** A chave de serviço (`service_role`) nunca entra.

### 5.2 Servidor

| Segredo | Onde fica no local | Onde fica na produção | Quem usa |
|---------|--------------------|-----------------------|----------|
| `SUPABASE_AUTH_EXTERNAL_GOOGLE_SECRET` | `supabase/.env`, lido pelo `config.toml` com `env()` | Painel do Supabase, Auth → Google | Login com Google |
| `ANTHROPIC_API_KEY` | `supabase/functions/.env` | `supabase secrets set` | `process-receipt` (fatia 6) |
| `RECEIPT_MODEL` | `supabase/functions/.env` | `supabase secrets set` | Modelo da Claude API, trocável sem novo deploy (`stacks.md`, 6.2). Desde a medição de 25/11/2026, `claude-haiku-5-5` (`comprovantes-ia.md`, seção 9) |
| `INTERNAL_FUNCTION_KEY` | `supabase/functions/.env` e o Vault local (segredo `internal_function_key`), com o valor só do local `local-internal-key-voleiin`, gravado pelo `seed.sql` | `supabase secrets set` e o Vault da produção, com o mesmo valor, gerado na hora | `storage-cleanup`, chamada pelo `pg_cron` (fatia 6) |
| `project_url` (Vault) | `http://kong:8000`, o gateway visto de dentro da rede do Docker, gravado pelo `seed.sql` | `https://zmokpmovphikmobynssy.supabase.co`, gravado no Vault da produção | Endereço que o `pg_cron` chama pelo `pg_net` (research R9 de `specs/011-pagamentos-etapa-c`) |
| `FCM_SERVICE_ACCOUNT` | `supabase/functions/.env`, com o JSON da conta de serviço em base64 numa linha (`base64 -w0`) | `supabase secrets set`, do mesmo jeito | `send-push` (fatia 7, seção 7) |
| `FCM_BASE_URL`, `GOOGLE_TOKEN_URL` | Só no `functions serve` dos testes (`scripts/functions-serve-stub.sh`), apontando para o dublê do FCM. Sem elas, a função usa `https://fcm.googleapis.com` e `https://oauth2.googleapis.com/token` | Não se definem | Testes de `send-push` (fatia 7), como o `ANTHROPIC_BASE_URL` da fatia 6 |
| SMTP do Resend | Não se aplica (Mailpit) | Painel, Auth → SMTP: host `smtp.resend.com`, usuário `resend`, senha = chave da API do Resend | E-mails de autenticação |

O SMTP e o limite de e-mails por hora só são configurados pelo painel: o `supabase config push` não os leva.

### 5.3 GitHub (*secrets* do repositório)

| Segredo | Uso |
|---------|-----|
| `PROD_SUPABASE_PUBLISHABLE_KEY`, `GOOGLE_WEB_CLIENT_ID` | Gerar o `env/prod.json` no `release.yml`. A chave pública serve também à consulta semanal contra a pausa (D7 do `plano-lancamento.md`). Gravados pelo responsável em 08/12/2026, a partir do `app/env/prod.json` |
| `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD` | Assinar o APK e o AAB no `release.yml` (`release.md`, seção 3). Gravados pelo responsável em 08/12/2026 |

O ref do projeto (`zmokpmovphikmobynssy`) e a URL não são segredo e ficam no workflow. **Não há** `SUPABASE_ACCESS_TOKEN` nem `SUPABASE_DB_PASSWORD` no GitHub: migrações e Edge Functions são publicadas à mão, com o ensaio (D6).

**Na máquina que faz o build de release fora do CI:** `app/android/key.properties`, fora do Git, com `storeFile` (caminho absoluto do `.jks`, fora do repositório), `storePassword`, `keyAlias` e `keyPassword`. O `build.gradle.kts` lê esse arquivo ou, no CI, as variáveis `ANDROID_KEYSTORE_PATH` (o `.jks` decodificado no disco temporário do job), `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS` e `ANDROID_KEY_PASSWORD`; sem nenhum dos dois, o build de release para com "Chave de release ausente" (`release.md`, seção 3). **Consequência:** o build da produção numa máquina sem o `key.properties` (a outra máquina, por exemplo) não sai mais assinado com a chave de debug; o build de debug não muda.

## 6. Supabase Auth e login com Google

### 6.1 E-mail, código e senha (fatia 2)

Os três e-mails de conta levam um código de 6 dígitos (ADR 0017). No local, as opções ficam no `supabase/config.toml`. Na produção, as mesmas opções são ajustadas no painel (Authentication → Sign In / Providers, Email Templates e Rate Limits), porque o SMTP e os limites não vão pelo `supabase config push` (seção 5.2).

| Opção (`config.toml`) | Valor | Por quê |
|-----------------------|-------|---------|
| `[auth.email] enable_confirmations` | `true` | Sem confirmação não há sessão (RF02) |
| `[auth.email] double_confirm_changes` | `false` | Na troca de e-mail, o código vai só ao endereço novo (RF106) |
| `[auth.email] otp_length` e `otp_expiry` | `6` e `3600` | Código de 6 dígitos, válido por 1 hora |
| `[auth] minimum_password_length` | `8` | Decisão de 12/11/2026 (`docs/ui/telas.md`, seção 5) |
| `[auth] password_requirements` | `""` | Sem exigir número ou símbolo |
| `[auth.email.template.confirmation]`, `.recovery`, `.email_change` | `subject` e `content_path = "./supabase/templates/<arquivo>.html"` | Textos e assuntos no `docs/copy.md`, seção 6.9 |
| `[auth] site_url` | Fica como está | Sem link nos e-mails, o endereço não é usado |

- **No local,** os e-mails caem no Mailpit (seção 4), que também é lido pelos testes de integração (`testes-referencia.md`, seção 10.4).
- **Limite de envio:** o padrão local é `email_sent = 2` por hora, o que trava o "Reenviar código" e os testes de integração. O `config.toml` sobe para `30` no local. Na produção, com o SMTP do Resend, o limite fica no painel, em 30 por hora.
- **Modelos:** cada arquivo citado em `content_path` precisa existir antes do `supabase start`. Sem ele, o Docker cria uma pasta com o nome do arquivo (seção 11).

### 6.2 Login com Google

Usa o projeto `VoleiIn` do Google Cloud, já criado no v0.

- **Cliente web:** seu ID é o `GOOGLE_WEB_CLIENT_ID` do app e o `client_id` de `[auth.external.google]` no `config.toml`. O segredo dele é o `SUPABASE_AUTH_EXTERNAL_GOOGLE_SECRET`.
- **Clientes Android:** um por certificado que assina o app, todos com o pacote `br.com.voleiin`:
  - a chave de debug **de cada máquina** de desenvolvimento;
  - a chave de release (`release.md`, seção 3), que assina o app do Firebase e, depois, o da Google Play, enviada como chave de assinatura própria. Se a Play exigir uma chave de *upload* diferente, ela só assina o envio e não precisa de cliente.

O cliente da chave de release (SHA-1 no `release.md`, seção 3) foi criado pelo responsável em 08/12/2026.

SHA-1 da chave de debug desta máquina:

```bash
keytool -list -v -keystore ~/.android/debug.keystore -alias androiddebugkey -storepass android
```

**No `config.toml`,** além do `client_id` e do `secret`, o `[auth.external.google]` leva `skip_nonce_check = true`: o app troca o ID token por sessão (`signInWithIdToken`) sem enviar *nonce*. O `supabase start` exige a variável do segredo mesmo sem ninguém entrar com Google; no CI ela recebe um valor qualquer (research R11 de `specs/001-conta-e-perfil`).

Sem o SHA-1 cadastrado, o seletor de contas abre, a conta é escolhida e o login falha. O `adb logcat` mostra `UNREGISTERED_ON_API_CONSOLE`. Depois de uma falha, o Google Play Services guarda o veredito por alguns minutos: espere uns dez minutos antes de concluir que o cadastro não pegou.

### 6.3 Claude API (fatia 6)

Feito pelo responsável na Claude Console (`platform.claude.com`), antes da sessão 2 da etapa B. A chave nunca passa pela conversa com o agente.

1. Criar a conta, se ainda não houver, e colocar um crédito pequeno (US$ 5), com a recarga automática **desligada**.
2. Criar o workspace `voleiin`.
3. Configurar no workspace a notificação por e-mail em **US$ 4** (`comprovantes-ia.md`, seção 10), sem limite de gasto em US$ 5.
4. Criar a chave `voleiin-local` e gravá-la em `supabase/functions/.env`, em `ANTHROPIC_API_KEY`. Criar a chave `voleiin-prod` só na sessão 4 da etapa B e gravá-la com `! supabase secrets set ANTHROPIC_API_KEY=... --project-ref zmokpmovphikmobynssy`.
5. `RECEIPT_MODEL` fica para o agente, depois da medição (`comprovantes-ia.md`, seção 9).

**Feito em 25/11/2026:** os passos 1 a 4, com a chave `voleiin-local`. A Console ofereceu a notificação por valor, ativada em US$ 4. O agente conferiu a chave sem exibi-la, pela lista de modelos da API, e gravou `RECEIPT_MODEL=claude-haiku-5-5` no `supabase/functions/.env` depois da medição.

## 7. Firebase (fatia 7)

Um projeto Firebase, `voleiin`, com um app Android `br.com.voleiin`. `flutterfire configure` gera `app/lib/firebase_options.dart` e `app/android/app/google-services.json`. Os dois vão para o Git: identificam o projeto e não são segredo, como a chave pública do Supabase. A credencial que envia push é a `FCM_SERVICE_ACCOUNT`, que fica só no servidor. O mesmo projeto Firebase atende o local e a produção: o FCM é grátis, e o token do aparelho já diz para onde vai o push.

**Feito pelo responsável, antes da sessão 2 da etapa A** (decisão de 30/11/2026). A chave nunca passa pela conversa com o agente.

1. No console do Firebase (`console.firebase.google.com`), criar o projeto `voleiin`, sem o Google Analytics, no plano grátis (Spark).
2. Adicionar um app Android com o pacote `br.com.voleiin`. Não é preciso baixar o `google-services.json`: o `flutterfire configure` o gera na sessão 3.
3. Em Configurações do projeto → Contas de serviço, gerar uma chave privada (JSON) e guardá-la fora do repositório (por exemplo, `~/voleiin-fcm.json`).
4. Gravar no `supabase/functions/.env` a linha `FCM_SERVICE_ACCOUNT=` seguida da saída de `base64 -w0 ~/voleiin-fcm.json`.

**Na sessão 3 da etapa A:** o responsável roda `! firebase login`, e o agente roda `flutterfire configure --project=<id do projeto> --platforms=android --android-package-name=br.com.voleiin` em `app/`. **Feito em 30/11/2026:** o Firebase CLI entrou pelo npm do nvm (`npm install -g firebase-tools`, sem sudo), e o FlutterFire CLI, por `dart pub global activate flutterfire_cli`, chamado por `~/.pub-cache/bin/flutterfire` (a pasta não está no PATH). O `firebase login` faz perguntas e abre o navegador: o responsável o roda no próprio terminal, porque o `!` não aceita resposta no meio. O `flutterfire configure --yes` registrou o app Android no projeto e acrescentou o plugin `com.google.gms.google-services` ao Gradle. **Na sessão 4:** o responsável roda `! supabase secrets set FCM_SERVICE_ACCOUNT=$(base64 -w0 ~/voleiin-fcm.json) --project-ref zmokpmovphikmobynssy`.

### 7.1 App Distribution e Crashlytics (lançamento)

No mesmo projeto `voleiin`, sem custo (decisões D1 e D5 do `plano-lancamento.md`). Feito pelo responsável, no console do Firebase, antes da sessão L4.

1. **Crashlytics:** em **Crashlytics**, ativar para o app `br.com.voleiin`. O resto (pacote, plugin do Gradle e o teste de falha forçada) é do agente, na sessão L2 (ADR 0021).
   - **Teste da falha forçada:** `flutter build apk --release --dart-define-from-file=env/local.json --dart-define=CRASHLYTICS_TEST=true`, instalar no emulador e abrir: 5 s depois, o app lança um `StateError`, gravado como falha fatal e enviado ao abrir de novo. Com `adb shell setprop log.tag.FirebaseCrashlytics DEBUG`, o logcat mostra `Sending report through Google DataTransport`. Feito em 08/12/2026; o evento aparece no console em alguns minutos. Esse build nunca vai a ninguém.
2. **App Distribution:** em **App Distribution**, aceitar os termos e, em **Testadores e grupos**, criar o grupo `testers` com o e-mail da conta Google de cada testador (até 20 aparelhos, contando o do responsável, pela conta de distribuição limitada do Android Developer Console, `plano-lancamento.md`, 5.4).
3. **Firebase CLI**, para distribuir pela linha de comando: o `firebase login` já foi feito na fatia 7 (seção 7). A distribuição está no `release.md`, seção 5.

Os e-mails dos testadores ficam no Firebase, nunca no repositório.

## 8. Seeds de desenvolvimento

`supabase/seed.sql` roda a cada `supabase db reset`, **só no local**. Ele insere direto nas tabelas, como `postgres`, sem passar pelas funções, para montar cenários que levariam muitos passos pelo app. Ele nunca roda na produção.

**Personagens**, os mesmos de `testes-referencia.md` e de `regras-negocio.md`:

| Pessoa | E-mail | Papel nos cenários |
|--------|--------|---------------------|
| Ana | `ana@voleiin.test` | Recebedora, com chave Pix, admin do grupo |
| Bruno | `bruno@voleiin.test` | Membro, participante |
| Carla | `carla@voleiin.test` | Membro, participante, às vezes na espera |
| Diego | `diego@voleiin.test` | Sem grupo, para os testes de "sem contexto" (RN107) |

**Perfis da fatia 2:** Ana com telefone visível e chave CPF; Bruno com o apelido `Brunão`, telefone oculto e chave e-mail; Carla com o apelido `Carlinha`, sem telefone e com chave aleatória; Diego só com o nome. Os fluxos L09 a L11 devolvem esses valores no fim (`testes-referencia.md`, 10.4).

**Grupos da fatia 3**, com IDs e códigos fixos para os testes de Deno e os fluxos L12 a L14 (`testes-referencia.md`, seção 11):

| Grupo | ID | Código | Membros | Solicitação pendente |
|-------|----|--------|---------|----------------------|
| Vôlei de Quinta | `00000000-0000-0000-0000-000000000101` | `VoleiQuinta1` | Ana (admin), Bruno e Carla | — |
| Vôlei de Domingo | `00000000-0000-0000-0000-000000000102` | `VoleiDomingo` | Bruno (admin) | Diego |

Diego continua sem grupo: a solicitação pendente não é contexto (RN107), e ele serve aos testes de "sem contexto" com a Ana e a Carla. Só o Bruno, admin do Domingo, vê o perfil do Diego (RN107, exceção 2). Os grupos não têm foto no seed.

**Jogos da fatia 4**, todos do Vôlei de Quinta, salvo o avulso, com IDs e códigos fixos para os fluxos L15 a L19 (`testes-referencia.md`, seção 12). "Dia +2" é o dia de hoje mais dois em `America/Fortaleza`, e as horas são desse fuso. Diego fica fora de todos, para os testes de "sem contexto".

| Jogo | ID | Código | Quando | Local, total e limite | Lista | Outros |
|------|----|--------|--------|-----------------------|-------|--------|
| Quinta Aberto | `00000000-0000-0000-0000-000000000201` | `JogoAberto01` | Dia +2, 20h às 22h, prazo às 18h | Quadra do Sesc, com link do Maps; R$ 120,00; 12 | Ana | Carla cancelou no prazo. Status Aberto |
| Quinta Confirmado | `00000000-0000-0000-0000-000000000202` | `JogoCheio001` | Dia +3, 20h às 22h, prazo às 18h | Ginásio Verdão; R$ 60,00; 2 | Ana e Carla | Bruno na espera. Status Confirmado |
| Quinta em andamento | `00000000-0000-0000-0000-000000000203` | `JogoAndamen1` | Começou 30 min antes do `db reset` e termina 90 min depois; prazo 3 h antes do início | Quadra do Sesc; R$ 120,00; 12 | Ana, Bruno e Carla | Status Aberto, em andamento |
| Quinta cancelado | `00000000-0000-0000-0000-000000000204` | `JogoCancel01` | Dia +4, 20h às 22h, prazo às 18h | Quadra do Sesc; R$ 120,00; 12 | Ana e Bruno | Cancelado pela Ana |
| Quinta prazo vencido | `00000000-0000-0000-0000-000000000205` | `JogoPrazo001` | Começa 1 h depois do `db reset`; prazo 1 h antes dele | Ginásio Verdão; R$ 60,00; 6 | Ana | Bruno cancelou fora do prazo, 30 min antes do `db reset` |
| Jogo da Carla | `00000000-0000-0000-0000-000000000206` | `JogoCarla001` | Dia +5, 19h às 21h, prazo às 17h | Arena Delta; R$ 80,00; 8 | Carla e Ana | Carla é a recebedora e a única admin (L19) |
| Avulso da Ana | `00000000-0000-0000-0000-000000000207` | `JogoAvulso01` | Dia +6, 18h às 20h, prazo às 16h | Praia do Coqueiro; R$ 40,00; 4 | Ana | Sem grupo |
| Quinta concluído (fatia 5) | `00000000-0000-0000-0000-000000000208` | `JogoConclu01` | Dia −1, 20h às 22h, prazo às 18h | Quadra do Sesc; R$ 60,00; 6 | Ana, Bruno e Carla | Concluído pela Ana no seed, com `complete_game_core`: parte de R$ 10,00, um `share` para o Bruno e outro para a Carla, R$ 40,00 por conta da Ana. O do Bruno fica Pendente; desde a etapa A da fatia 6, o da Carla fica Pago, marcado pela Ana com `mark_charge_paid` (research R6 de `specs/009-pagamentos-etapa-a`) |
| Quinta aguardando conclusão (fatia 5) | `00000000-0000-0000-0000-000000000209` | `JogoAguard01` | Terminou 10 min antes do `db reset`; início 2 h antes do fim, prazo 2 h antes do início | Ginásio Verdão; R$ 90,00; 3 | Ana, Bruno e Carla | Status Confirmado (lista cheia), depois do fim. É o jogo do L20: R$ 30,00 por vaga e R$ 60,00 a receber (decisão de 18/11/2026). O L21 usa o mesmo jogo: cada um roda logo depois de um `db reset` |
| Quinta com multas (fatia 5, etapa B) | `00000000-0000-0000-0000-000000000210` | `JogoMultas01` | Dia −2, 20h às 22h, prazo às 18h | Ginásio Verdão; R$ 40,00; 4 | Ana e Carla | Bruno cancelou fora do prazo, às 18h30. Concluído pela Ana no seed com a Carla faltosa: parte de R$ 10,00, `absence_penalty` Pendente da Carla e `late_cancellation_penalty` do Bruno, mantida pelas vagas ociosas e isentada pela Ana com `waive_penalty` (research R4 de `specs/007-conclusao-etapa-b`) |
| Quinta com troca (fatia 5, etapa C) | `00000000-0000-0000-0000-000000000211` | `JogoTroca001` | Dia −3, 20h às 22h, prazo às 18h | Quadra da Lagoa; R$ 60,00; 3 | Ana, Bruno e Carla | Concluído pela Ana no seed (parte de R$ 20,00), que depois passa o recebimento para a Carla com `change_receiver`: a Carla é a recebedora, com o `share` dela Isento; o do Bruno e um `share` novo da Ana ficam Pendentes para a Carla (research R7 de `specs/008-conclusao-etapa-c`) |
| Quinta com comprovantes (fatia 6, etapa B) | `00000000-0000-0000-0000-000000000212` | `JogoCompr001` | Dia −4, 20h às 22h, prazo às 18h | Ginásio Verdão; R$ 60,00; 3 | Ana, Bruno e Carla | Concluído pela Ana no seed (parte de R$ 20,00). Comprovantes gravados pela `record_receipt`, com a leitura pronta: o da Carla aprovado automaticamente pela chave (o perfil da Ana tem um nome só), com o valor Pago; o do Bruno recusado pela Ana, com observação, e depois um Em análise, com o nome lido sem conferir. Os decididos ficam com o arquivo apagado, e o Em análise, com um caminho sem arquivo (research R12 de `specs/010-pagamentos-etapa-b`) |

- Em todos, quem está primeiro na lista é o admin e o recebedor, e o `game_limit_history` tem a linha do limite inicial.
- O jogo em andamento, o de prazo vencido e o aguardando conclusão dependem da hora do `supabase db reset`. Desde a fatia 5, o `pg_cron` local conclui sozinho todo jogo que passa de 1 h depois do fim (`auto_complete_due_games`): o aguardando conclusão vira Concluído uns 50 min depois do reset, e os outros dois, umas horas depois. Para voltar ao cenário, rode o `db reset` de novo. Desde a etapa B da fatia 7, o `pg_cron` local também roda os lembretes a cada 5 minutos (`send_game_reminders`): logo depois do reset, o prazo vencido gera o lembrete de início, e o aguardando conclusão, o aviso de fim à Ana, que aparecem no sino. A cobrança das 9h e das 20h (`send_charge_reminders`) roda no horário de Fortaleza, para quem tem valor Pendente no seed.

- Senha de todos: `voleiin123`. Contas com e-mail já confirmado e termos aceitos na versão vigente, que vem de `current_terms_versions()` (`contratos-api.md`, seção 9). O seed grava a mesma versão (`1.0`); quando uma migração trocar a versão, o seed muda junto.
- IDs fixos (UUIDs legíveis, como `00000000-0000-0000-0000-00000000000a` para a Ana), para que testes e anotações possam citá-los.
- O domínio `.test` é reservado e nunca entrega e-mail.
- **Contas de teste da concorrência:** o `deno test` cria, se faltarem, as contas `conc-00@voleiin.test` a `conc-26@voleiin.test` e o grupo "Concorrência", com os jogos de cada repetição (research R7 de `specs/003-jogo-etapa-a`). Elas não fazem parte do seed, não têm contexto com os personagens acima e somem no próximo `supabase db reset`.

**Cenários:** o seed cresce a cada fatia, só com o que ela usa:

| Fatia | Acrescenta |
|-------|------------|
| 1 | As quatro contas, para o login técnico |
| 2 | Perfis completos: apelido, telefone visível e oculto, chave Pix. O aceite dos termos na versão `1.0`, a mesma de `current_terms_versions()` |
| 3 | Dois grupos com admin e membros e uma solicitação pendente (tabela acima) |
| 4 | Sete jogos: Aberto, Confirmado (com espera), em andamento, Cancelado, com o prazo vencido, um com a Carla como recebedora e um avulso; passagens canceladas no prazo e fora dele (tabela acima) |
| 5 | Etapa A: um jogo Concluído com valores e um aguardando conclusão (tabela acima). Etapa B: uma multa Pendente e um valor Isento, no Quinta com multas (tabela acima). Etapa C: troca de recebedor, no Quinta com troca (tabela acima) |
| 6 | Etapa A: um valor Pago marcado pela Ana, o da Carla no Quinta concluído (tabela acima). Etapa B: um jogo do Quinta com valores Em análise e Pago por comprovante, e comprovantes nos três status. O `seed.sql` não envia arquivos: os decididos ficam com o arquivo já apagado, e o Em análise, com um caminho sem arquivo (a tela mostra o erro de abrir). Os fluxos enviam os próprios arquivos. Etapa C: nada (cada fluxo cria a conta que exclui) |
| 7 | Etapa A: notificações lidas e não lidas da Ana e do Bruno, de tipos das quatro primeiras categorias, com textos finais, e a categoria **Cobrança diária** desligada para o Bruno. Etapa B: nada (os fluxos L27 e L29 preparam o próprio jogo, como o L22) |
| 8 | Nada: os testes da prévia e os fluxos L30 a L32 usam os códigos fixos dos grupos e dos jogos (tabelas acima) |

Jogos com horário relativo usam `now()` (por exemplo, `now() + interval '2 days'`), para o seed continuar válido em qualquer data.

## 9. Produção

**O agente pode executar esta seção** (decisão de 13/11/2026, `trabalho-com-agente.md`, seções 7 e 8). O que pede senha ou login interativo fica com o responsável, com `! <comando>`. Antes de cada `supabase db push`, o agente roda o ensaio da seção 9.2.

### 9.1 Acesso e pausa

- Numa máquina nova: `supabase login` e `supabase link --project-ref zmokpmovphikmobynssy`. O vínculo fica em `supabase/.temp/`, fora do Git.
- O plano grátis pausa o projeto após 1 semana sem uso. Pausado, o CLI responde `ProjectPausedError`. Para reativar, use o painel (sem custo, em poucos minutos, por até 90 dias depois da pausa). O que conta como "uso" é a **atividade de consultas no banco** vinda de usuários (chamadas da API ou do app): algumas por dia na semana bastam. Jobs do `pg_cron` não contam, porque rodam dentro do próprio projeto. A Supabase avisa por e-mail uma semana antes de pausar (confirmado em 12/11/2026, `requisitos-nao-funcionais.md`, seção 8).

### 9.2 Migração na produção, com ensaio

Não há backup (RNF09) nem banco remoto de teste. Por isso, **depois do lançamento**, cada migração é ensaiada antes com uma cópia dos dados reais. A cópia guardada serve de foto do banco antes da mudança. Não é backup contínuo.

1. **Baixar a cópia** para uma pasta fora do repositório:
   ```bash
   mkdir -p ~/voleiin-dumps && chmod 700 ~/voleiin-dumps
   supabase db dump --linked -f ~/voleiin-dumps/schema.sql
   supabase db dump --linked --data-only --use-copy -s public,auth -f ~/voleiin-dumps/data.sql
   ```
   Os dados saem só de `public` e `auth`. O `storage` fica de fora: as linhas de `storage.buckets` já nascem da migração (o `COPY` delas dá chave duplicada), as outras tabelas do `storage` pertencem ao `supabase_storage_admin` (o `COPY` dá `permission denied`), e os arquivos em si não vêm no dump.
2. **Montar o banco local no estado da produção**, sem o seed:
   ```bash
   supabase migration list --linked          # última migração aplicada na produção
   supabase db reset --version <essa versão> --no-seed
   docker cp ~/voleiin-dumps/data.sql supabase_db_VoleiIn:/tmp/data.sql
   docker exec supabase_db_VoleiIn psql -U postgres -d postgres -v ON_ERROR_STOP=1 -q -f /tmp/data.sql
   docker exec supabase_db_VoleiIn rm /tmp/data.sql
   ```
   O `psql` roda dentro do container do banco, e não precisa estar instalado na máquina. O dump começa com `session_replication_role = replica`, então as *triggers* (como a que cria o perfil a partir de `auth.users`) não disparam na carga.
3. **Aplicar a migração nova** no local (`supabase migration up`) e conferir: a migração termina sem erro, `supabase test db` passa e as contagens das tabelas afetadas batem com o esperado.
4. **Publicar** à mão, pelo agente ou pelo responsável, na raiz do repositório. Não há workflow de deploy do servidor: o GitHub Actions só faz o build do app (D6 do `plano-lancamento.md`, `release.md`, seção 4):
   ```bash
   supabase login                                        # uma vez por máquina
   supabase link --project-ref zmokpmovphikmobynssy      # pede a senha do banco
   supabase migration list --linked                      # confere o que já foi aplicado
   supabase db push                                      # aplica as migrações novas
   ```
5. **Guardar a cópia** até a próxima migração, que a substitui. A cópia tem telefone, chave Pix e e-mails: fica só nesta máquina, nunca no Git nem em nuvem.

Até a limpeza da sessão L3, a cópia só tem dados de teste; depois dela, tem os dados reais dos testadores. **O procedimento foi validado na fatia 1, em 12/11/2026**, com a produção recém-migrada e ainda vazia: os comandos acima já trazem as correções que a validação mostrou (dados só de `public` e `auth`, `--no-seed` e o `psql` do container). As colunas de `auth` da produção e do Supabase local bateram, porque o `COPY` de cada tabela cita as colunas e passou. Os testes pgTAP criam os personagens do seed que usam, então passam também no banco do ensaio, que não tem seed.

### 9.3 Limpeza do projeto do v0 (fatia 1)

**Feita em 12/11/2026**, pelo agente, com autorização expressa do responsável para esta tarefa. O projeto tinha só o esquema do v0, sem dados: nenhuma conta, nenhum bucket ou arquivo, sem `pg_cron` e sem Edge Functions. Foram apagados os esquemas `privado` e `public` (recriado vazio, com os privilégios padrão) e as 14 linhas do histórico de migrações. Em seguida, `supabase db push` aplicou as 13 migrações da fatia 1. Conferência: 20 tabelas, todas com RLS, buckets `avatars` e `receipts`, e o advisor de segurança só com o aviso esperado de RLS sem política (`rls-matriz.md`). O registro abaixo fica como referência do que foi pedido.

O projeto `VoleiIn` tem o banco do v0, em português, e precisa ficar como novo antes da primeira migração do projeto atual:

- reativar o projeto (está pausado desde 2026-11);
- apagar os esquemas, tabelas, funções, *jobs* do `pg_cron`, buckets do Storage e a Edge Function `enviar-push` do v0;
- apagar as contas de teste de `auth.users`;
- apagar o histórico de migrações do v0 (`supabase_migrations.schema_migrations`), para que `supabase migration list --linked` comece vazio;
- manter: região, SMTP do Resend, provedor Google e domínio de e-mail;
- conferir com `supabase migration list --linked` e com os advisors do painel.

### 9.4 Migrações da fatia 2 (13/11/2026)

**Feita em 13/11/2026**, pelo agente, já com o acesso à produção liberado (`trabalho-com-agente.md`, seção 8). A produção tinha as 13 migrações da fatia 1 e nenhuma conta.

- Ensaio da seção 9.2: cópia em `~/voleiin-dumps`, banco local montado na versão `20261111121200` sem seed, as 6 migrações novas aplicadas sem erro e os 145 testes pgTAP verdes. Nenhuma tabela sem RLS.
- `supabase db push --dry-run` listou as mesmas 6, sem seed nem roles, e o `supabase db push` as aplicou: `20261113120000` a `20261113120400` e `20261113162203` (CNPJ alfanumérico).
- Conferência: `list_migrations` com as 19 migrações. Advisors só com avisos INFO: RLS sem política nas 17 tabelas das fatias seguintes (eram 20; `profiles`, `profile_private` e `terms_acceptances` ganharam política) e, em desempenho, chaves estrangeiras sem índice e índices sem uso, num banco ainda vazio.
- **Auth da produção (13/11/2026):** a produção ainda tinha os modelos de e-mail do v0, sem o código no assunto, e `otp_expiry = 300`. O `supabase config push` levou os três modelos de `supabase/templates/` e `otp_expiry = 3600` (seção 6.1). Ficaram como estavam na produção, de propósito: `max_frequency = 1m` (o `1s` do `config.toml` é para os testes locais) e `secure_password_change = true` (os fluxos do app entram de novo antes de trocar a senha). Para levar só isso, o push rodou de uma cópia temporária do `config.toml` com esses dois valores iguais aos da produção. O SMTP do Resend e o Google, mantidos do v0, continuaram.
- **M03 e M04** conferidos com o responsável, no celular, com o build da produção: os três e-mails chegaram pelo Resend, de `nao-responda@mail.voleiin.com.br`, com o código no assunto; cadastro por e-mail, Google e vinculação funcionaram. Ficou na produção uma conta de teste do responsável, com as identidades `email` e `google`.

### 9.5 Migrações e Edge Function da fatia 3 (16/11/2026)

**Feita em 16/11/2026**, pelo agente. A produção tinha as 19 migrações das fatias 1 e 2 e uma conta (a de teste do responsável).

- Ensaio da seção 9.2: cópia em `~/voleiin-dumps`, banco local montado na versão `20261113162203` sem seed, as 4 migrações novas aplicadas sem erro e os 273 testes pgTAP verdes. Contagens iguais antes e depois (1 conta, 1 perfil, 2 aceites), grupos vazios e nenhuma tabela sem RLS.
- `supabase db push --dry-run` listou as mesmas 4, sem seed nem roles, e o `supabase db push` as aplicou: `20261115120000` a `20261115120300`.
- `supabase functions deploy preview-invite`, com `verify_jwt = false` vindo do `config.toml`. Ela só lê `SUPABASE_URL` e `SUPABASE_SERVICE_ROLE_KEY`, que o runtime fornece: nenhum segredo novo. Sem token, responde `401 NOT_AUTHENTICATED`.
- Conferência: `list_migrations` com as 23 migrações e `list_edge_functions` com a `preview-invite` ativa. Advisors:
  - INFO de RLS sem política em 14 tabelas das fatias seguintes (eram 17; `groups`, `group_members` e `group_join_requests` ganharam política).
  - WARN `authenticated_security_definer_function_executable` nas 10 funções de grupo: é o desenho, porque toda escrita com regra passa por função `security definer` que confere o papel (ADR 0004, `contratos-api.md`, seção 1). O aviso volta a cada fatia com funções novas e não pede ação.
  - WARN de Auth: proteção contra senha vazada desligada e poucas opções de MFA. Nenhum dos dois faz parte das fatias até aqui, e ficam como estão.
  - Desempenho: WARN `multiple_permissive_policies` em `profiles` e `group_join_requests` (as políticas separadas por caso da `rls-matriz.md`), INFO de chaves estrangeiras sem índice e índices sem uso, num banco quase vazio.
- **M05** conferido com o responsável, no celular, com o build da produção (`flutter build apk --release --dart-define-from-file=env/prod.json`, instalado por depuração sem fio): **Compartilhar** abriu o seletor do Android, e o texto chegou ao WhatsApp com o nome do grupo e o código no fim.

### 9.6 Migrações da etapa A da fatia 4 (17/11/2026)

**Feita em 17/11/2026**, pelo agente. A produção tinha as 23 migrações das fatias 1 a 3, uma conta e um grupo.

- Ensaio da seção 9.2: cópia em `~/voleiin-dumps`, banco local montado na versão `20261115120300` sem seed. A carga falhou na primeira vez: o Auth da produção ganhou colunas que o Supabase local ainda não tem (`one_time_tokens.link_token_hash`, `saml_providers.dedicated_scope`), e o `COPY` cita as colunas. As duas tabelas estavam vazias, então a carga rodou de uma cópia do dump sem os blocos `COPY` vazios (`data-local.sql`, na mesma pasta): sobram só as tabelas com dados, e nenhuma delas mudou de colunas. As 4 migrações novas aplicadas sem erro e os 398 testes pgTAP verdes. Contagens iguais antes e depois (1 conta, 1 perfil, 2 aceites, 1 grupo, 1 membro), jogos vazios e nenhuma tabela sem RLS.
- `supabase db push --dry-run` listou as mesmas 4, sem seed nem roles, e o `supabase db push` as aplicou: `20261116120000` a `20261116120300`. Nenhuma Edge Function nova.
- Conferência: `list_migrations` com as 27 migrações. Advisors:
  - INFO de RLS sem política em 9 tabelas das fatias seguintes (eram 14; `games`, `game_participants`, `game_waitlist`, `game_admins` e `game_limit_history` ganharam política).
  - WARN `authenticated_security_definer_function_executable` em 17 funções, as 10 de grupo e as 7 de jogo: é o desenho (seção 9.5).
  - Os mesmos WARN de Auth e de desempenho da seção 9.5, e INFO de chaves estrangeiras sem índice e índices sem uso.

### 9.7 Migração da etapa B da fatia 4 (17/11/2026)

**Feita em 17/11/2026**, pelo agente. A produção tinha as 27 migrações até a etapa A, uma conta, um grupo e o jogo de teste "Teste M06".

- Ensaio da seção 9.2: banco local na versão `20261116120300`, sem seed, com a carga de `data-local.sql` (o dump sem os blocos `COPY` vazios, pelo mesmo motivo da seção 9.6: `one_time_tokens` e `saml_providers` estavam vazias). A migração `20261117120000` aplicou sem erro, os 451 testes pgTAP passaram, e as contagens ficaram iguais antes e depois (1 conta, 1 perfil, 1 grupo, 1 membro, 1 jogo, 1 passagem, 1 admin, 1 linha de histórico de limite, 2 aceites) e nenhuma tabela sem RLS.
- `supabase db push --dry-run` listou só ela, e o `supabase db push` a aplicou.
- Advisors de segurança: os mesmos da seção 9.6, com o WARN `authenticated_security_definer_function_executable` em 20 funções (as 3 novas entram por desenho) e o INFO de RLS sem política nas 9 tabelas das fatias seguintes.

### 9.8 Migração da etapa C da fatia 4 (17/11/2026)

**Feita em 17/11/2026**, pelo agente. A produção tinha as 28 migrações até a etapa B, com os mesmos dados da seção 9.7.

- Ensaio da seção 9.2: banco local na versão `20261117120000`, sem seed, com a carga de `data-local.sql` (o dump sem os blocos `COPY` vazios). A migração `20261117130000` aplicou sem erro, os 505 testes pgTAP passaram, e as contagens ficaram iguais antes e depois (1 conta, 1 perfil, 1 grupo, 1 membro, 1 jogo, 1 passagem, 1 admin, 1 linha de histórico de limite, 2 aceites) e nenhuma tabela sem RLS.
- `supabase db push --dry-run` listou só ela, e o `supabase db push` a aplicou.
- Advisors de segurança: os mesmos da seção 9.7, com o WARN `authenticated_security_definer_function_executable` em 23 funções (as 3 novas entram por desenho) e o INFO de RLS sem política nas 9 tabelas das fatias seguintes.

### 9.9 Migrações da etapa A da fatia 5 (18/11/2026)

**Feita em 18/11/2026**, pelo agente. A produção tinha as 29 migrações até a fatia 4, com os mesmos dados da seção 9.7.

- Ensaio da seção 9.2: banco local na versão `20261117130000`, sem seed, com a carga de `data-local.sql` (o dump sem os blocos `COPY` vazios, como na seção 9.6). As migrações `20261118120000` (`completion_rls`) e `20261118120100` (`create_completion_functions`) aplicaram sem erro, os 632 testes pgTAP passaram, e as contagens ficaram iguais antes e depois (1 conta, 1 perfil, 1 grupo, 1 membro, 1 jogo, 1 passagem, 1 admin, 1 linha de histórico de limite, 2 aceites) e nenhuma tabela sem RLS. O job `auto-complete-due-games` ficou agendado a cada 5 min.
- O jogo de teste "Teste M06" estava Aberto, com fim em 21/11/2026 às 01:00 UTC. A migração não o tocou. Se ninguém o concluir, o `pg_cron` o conclui até 1 h 05 min depois do fim.
- `supabase db push --dry-run` listou as mesmas 2, sem seed nem roles, e o `supabase db push` as aplicou.
- Conferência: 31 migrações, o job ativo, nenhuma tabela sem RLS e nenhum valor a pagar. Advisors de segurança: o INFO de RLS sem política em 6 tabelas (eram 9; `charges`, `charge_events` e `receiver_changes` ganharam política), o WARN `authenticated_security_definer_function_executable` em 25 funções (`preview_complete_game` e `complete_game` entram por desenho; `auto_complete_due_games` não aparece no aviso, porque só o `pg_cron` a chama) e os mesmos WARN de Auth.

### 9.10 Migração da etapa B da fatia 5 (18/11/2026)

**Feita em 18/11/2026**, pelo agente. A produção tinha as 31 migrações até a etapa A da fatia 5, com os mesmos dados da seção 9.9.

- Ensaio da seção 9.2: cópia nova em `~/voleiin-dumps`, banco local na versão `20261118120100`, sem seed, com a carga de `data-local.sql` (o dump sem os blocos `COPY` vazios, como na seção 9.6). A migração `20261118130000` (`create_waive_penalty`) aplicou sem erro, os 710 testes pgTAP passaram, e as contagens ficaram iguais antes e depois (1 conta, 1 perfil, 1 grupo, 1 membro, 1 jogo, 1 passagem, 1 admin, 1 linha de histórico de limite, 2 aceites, nenhum valor) e nenhuma tabela sem RLS.
- `supabase db push --dry-run` listou só essa migração, sem seed nem roles, e o `supabase db push` a aplicou.
- Conferência: 32 migrações, nenhuma tabela sem RLS, nenhum valor a pagar, `waive_penalty` executável por `authenticated` e não por `anon`. O "Teste M06" continua Aberto, à espera do M08. Advisors de segurança: o INFO de RLS sem política nas mesmas 6 tabelas, o WARN `authenticated_security_definer_function_executable` em 26 funções (`waive_penalty` entra por desenho) e os mesmos WARN de Auth.

### 9.11 Migração da etapa C da fatia 5 (24/11/2026)

**Feita em 24/11/2026**, pelo agente. A produção tinha as 32 migrações até a etapa B da fatia 5, com 1 conta, 1 grupo e o "Teste M06".

- Ensaio da seção 9.2: cópia nova em `~/voleiin-dumps`, banco local na versão `20261118130000`, sem seed, com a carga de `data-local.sql` (o dump sem os blocos `COPY` vazios, como na seção 9.6). A migração `20261119120000` (`create_change_receiver`) aplicou sem erro, e as contagens ficaram iguais antes e depois (1 conta, 1 perfil, 1 grupo, 1 membro, 1 jogo, 1 passagem, 1 admin, 1 linha de histórico de limite, 1 notificação, 1 linha de auditoria, 2 aceites, nenhum valor), sem nenhuma tabela sem RLS.
- No ensaio, o pgTAP falhou na primeira vez com `RECEIVER_NEEDS_PIX_KEY`: os testes da etapa C usavam as chaves Pix do Bruno e da Carla do seed, que o banco do ensaio não tem. A base dos dois arquivos passou a gravar as chaves, sem resultado esperado alterado, e os 779 testes passaram no ensaio e no banco com seed.
- `supabase db push --dry-run` listou só essa migração, sem seed nem roles, e o `supabase db push` a aplicou.
- Conferência: 33 migrações, nenhuma tabela sem RLS, nenhum valor a pagar e nenhuma troca, `change_receiver` executável por `authenticated` e não por `anon`. Advisors de segurança: o INFO de RLS sem política nas mesmas 6 tabelas, o WARN `authenticated_security_definer_function_executable` em 27 funções (`change_receiver` entra por desenho) e os mesmos WARN de Auth.
- **M08:** o "Teste M06" terminou em 21/11/2026 às 01:00 UTC e está Concluído desde as 02:00:00 UTC, com `completion_mode = automatic` e a parte de R$ 20,00. O agente conferiu no banco da produção, e não na tela do celular.

### 9.12 Migração da etapa A da fatia 6 (25/11/2026)

**Feita em 25/11/2026**, pelo agente. A produção tinha as 33 migrações até a fatia 5, com 1 conta, 1 grupo e o "Teste M06", concluído.

- Ensaio da seção 9.2: cópia nova em `~/voleiin-dumps`, banco local na versão `20261119120000`, sem seed, com a carga de `data-local.sql` (o dump sem os 29 blocos `COPY` vazios, como na seção 9.6). A migração `20261124120000` (`create_manual_payment`) aplicou sem erro, os 813 testes pgTAP passaram, e as contagens ficaram iguais antes e depois (1 conta, 1 perfil, 1 grupo, 1 membro, 1 jogo, 1 passagem, 1 admin, 1 linha de histórico de limite, 1 notificação, nenhum valor, nenhum evento de valor e nenhuma troca), sem nenhuma tabela sem RLS.
- O primeiro `supabase db dump` do schema falhou com `password authentication failed for user "cli_login_postgres"`: a senha temporária do CLI venceu enquanto ele baixava a imagem do Postgres. O segundo passou.
- `supabase db push --dry-run` listou só essa migração, sem seed nem roles, e o `supabase db push` a aplicou.
- Conferência: 34 migrações, nenhuma tabela sem RLS, nenhum valor a pagar, `mark_charge_paid` e `revert_charge` executáveis por `authenticated` e não por `anon`, e `private.lock_charge` sem `execute` para `authenticated`. Advisors de segurança: o INFO de RLS sem política nas mesmas 6 tabelas, o WARN `authenticated_security_definer_function_executable` em 29 funções (as 2 novas entram por desenho) e os mesmos WARN de Auth.

### 9.13 Migrações e Edge Function da etapa B da fatia 6 (26/11/2026)

**Feitas em 26/11/2026**, pelo agente. A produção tinha as 34 migrações até a etapa A da fatia 6, com 1 conta, 1 grupo e o "Teste M06", concluído.

- **Segredos:** a chave `voleiin-prod` gravada pelo responsável em `ANTHROPIC_API_KEY` (seção 6.3, passo 4), sem passar pela conversa; o agente conferiu só o nome pelo `supabase secrets list` e gravou `RECEIPT_MODEL=claude-haiku-5-5`.
- Ensaio da seção 9.2: cópia nova em `~/voleiin-dumps`, banco local na versão `20261124120000`, sem seed, com a carga de `data-local.sql` (o dump sem os 29 blocos `COPY` vazios, como na seção 9.6). As migrações `20261125120000` (`receipts_rls`) e `20261125120100` (`create_receipt_functions`) aplicaram sem erro, os 905 testes pgTAP passaram, e as contagens ficaram iguais antes e depois (1 conta, 1 perfil, 1 grupo, 1 membro, 1 jogo, 1 passagem, 1 admin, 1 linha de histórico de limite, 1 notificação, 1 linha de auditoria, 2 aceites, 2 buckets, nenhum valor, nenhum evento de valor, nenhuma troca e nenhum comprovante), sem nenhuma tabela sem RLS.
- `supabase db push --dry-run` listou só essas duas, sem seed nem roles, e o `supabase db push` as aplicou. Depois, `supabase functions deploy process-receipt`, com `verify_jwt = false`.
- Conferência: 36 migrações, nenhuma tabela sem RLS, `receipts` com RLS e 1 política, 2 políticas do bucket `receipts` em `storage.objects`, o bucket privado com 10 MB e os 5 tipos, `record_receipt` só para a `service_role` (nem `authenticated` nem `anon`), `review_receipt` para `authenticated` e não para `anon`, e a `process-receipt` ativa, que responde `401 NOT_AUTHENTICATED` sem login. Advisors de segurança: o INFO de RLS sem política caiu para 5 tabelas (`receipts` ganhou a sua), o WARN `authenticated_security_definer_function_executable` em 30 funções (a `review_receipt` entra por desenho) e os mesmos WARN de Auth.
- **M09 em 29/11/2026**, pelo agente, no celular do responsável, por depuração sem fio, com o build da produção (`flutter build apk --release --dart-define-from-file=env/prod.json`). A segunda conta de teste entrou no grupo, e o jogo "Teste M09" (R$ 20,00, 2 vagas, o responsável como recebedor) foi concluído à mão, com R$ 10,00 a pagar pela segunda conta. Três comprovantes reais, de bancos diferentes, foram enviados um de cada vez, com a recusa do recebedor entre eles. O tempo vai do toque em **Enviar** até a gravação em `receipts`:

  | Comprovante | Arquivo | O que foi lido | Resultado | Tempo |
  |-------------|---------|----------------|-----------|-------|
  | Nubank | JPEG | Valor, data e hora, nome e chave de quem recebeu e ID: tudo igual ao arquivo | Em análise: valor, destinatário e data não conferem | 7,8 s |
  | Mercado Pago | JPEG | Data e hora, nome e ID iguais ao arquivo. O valor aparece como "R$ 4", sem centavos, e a normalização o deixa nulo (`comprovantes-ia.md`, seção 4). A chave está escondida e fica nula | Em análise | 4,2 s |
  | Banco do Brasil | PDF de 1 página | Tudo igual ao arquivo | Em análise: o destinatário confere (a chave do responsável), mas o valor e a data não | 4,4 s |

  De 2.463 a 2.689 tokens de entrada e de 97 a 454 de saída por leitura, cerca de US$ 0,001 nas três. O terceiro envio usou a última leitura automática (`auto_reads_used = 3`) e ficou Em análise, à espera da decisão do responsável. Antes do build, três ajustes nesta máquina, todos na seção 11: o `JAVA_HOME`, o `--android-skip-build-dependency-validation` e o `GOOGLE_WEB_CLIENT_ID` real no `env/prod.json`. O cliente Android com o SHA-1 da chave de debug desta máquina, criada em 25/11/2026, foi cadastrado pelo responsável em 29/11/2026 (seção 6.2).
- **Deploy da `process-receipt` em 29/11/2026**, depois do M09: a normalização passou a aceitar valor sem centavos (`R$ 4` vale R$ 4,00, NM06, `comprovantes-ia.md`, seção 4). `supabase functions deploy process-receipt`. A função responde `401` sem login, e os advisors seguem iguais aos de cima.

### 9.14 Migrações e Edge Function da etapa C da fatia 6 (30/11/2026)

**Feitas em 30/11/2026**, pelo agente. A produção tinha as 36 migrações até a etapa B da fatia 6, com 2 contas (o responsável e a segunda conta de teste, do M09), 1 grupo, o "Teste M06" e o "Teste M09", concluídos.

- Ensaio da seção 9.2: cópia nova em `~/voleiin-dumps`, banco local na versão `20261125120100`, sem seed, com a carga de `data-local.sql` (o dump sem os 25 blocos `COPY` vazios, como na seção 9.6). As migrações `20261130120000` (`create_delete_account`) e `20261130120100` (`create_storage_cleanup`) aplicaram sem erro, os 968 testes pgTAP passaram, e as contagens ficaram iguais antes e depois (2 contas, 2 perfis, 2 linhas privadas, 4 aceites, 1 grupo, 2 membros, 1 pedido de entrada, 2 jogos, 3 passagens, 2 admins, 2 linhas de histórico de limite, 1 valor, 6 eventos de valor, 3 comprovantes, nenhuma troca, 11 notificações e 2 linhas de auditoria), sem nenhuma tabela sem RLS. As 2 contas seguiram ativas (`deleted_at` nulo), porque a `require_uid` passou a barrar conta excluída.
- `supabase db push --dry-run` listou só essas duas, sem seed nem roles, e o `supabase db push` as aplicou.
- **Segredos:** a `INTERNAL_FUNCTION_KEY` foi gerada no shell (`openssl rand -hex 32`), sem passar pela conversa, e gravada com `supabase secrets set` e no Vault (`internal_function_key`), pelo `supabase db query --linked` com um arquivo SQL temporário apagado logo depois. No Vault também foi o `project_url` = `https://zmokpmovphikmobynssy.supabase.co`.
- `supabase functions deploy storage-cleanup`, com `verify_jwt = false`. Sem o cabeçalho `x-internal-key` ou com uma chave errada, a função responde `401 NOT_AUTHENTICATED`.
- **Caminho do agendamento:** com a `list_storage_cleanup()` vazia na produção (nada a apagar), `select private.request_storage_cleanup()` chegou à função pelo `pg_net`, e o `net._http_response` registrou `200` com `{"receipts_deleted":0,"orphans_deleted":0,"photos_deleted":0}`: a chave do Vault é a mesma do `secrets`.
- Conferência: 38 migrações, nenhuma tabela sem RLS, as tarefas `auto-complete-due-games` (`*/5 * * * *`) e `storage-cleanup` (`0 7 * * *`) no `pg_cron`, `delete_account` para `authenticated` e não para `anon`, `list_storage_cleanup` só para a `service_role`, e `mark_receipts_file_deleted` e `private.request_storage_cleanup` sem `execute` para `authenticated`. Advisors de segurança: o INFO de RLS sem política nas mesmas 5 tabelas, o WARN `authenticated_security_definer_function_executable` em 31 funções (a `delete_account` entra por desenho) e os mesmos WARN de Auth.
- **M10 em 30/11/2026**, pelo agente, no celular do responsável, por depuração sem fio, com o build da produção feito na máquina do Flutter 3.47.7, sem os ajustes de `JAVA_HOME` e de AGP da seção 11 (o SHA-1 da chave de debug desta máquina já estava cadastrado). Como a chave é outra, o `adb install -r` recusou com `INSTALL_FAILED_UPDATE_INCOMPATIBLE`, e o app foi desinstalado antes (seção 11). A conta excluída foi a segunda conta de teste, só com Google:
  1. Ela ainda devia os R$ 10,00 do "Teste M09", com o comprovante Em análise, o que bloquearia a exclusão (`pending_charges`). O responsável, como recebedor, aprovou o comprovante pelo app (**Para conferir**), e o valor ficou Pago.
  2. Na segunda conta, Perfil → **Excluir conta** → **Excluir minha conta** → **Excluir**: o app voltou ao login com "Conta excluída.". No banco: o perfil como "Usuário removido", sem apelido nem foto, `deleted_at` preenchido, telefone e chave Pix nulos, o e-mail trocado por `deleted-<id>@deleted.invalid`, `banned_until` em 9999, nenhuma identidade nem sessão, fora do grupo, e o valor Pago mantido no histórico.
  3. Entrar de novo com o mesmo Google criou uma conta nova, com outro id: o app pediu os termos outra vez, e a conta nasceu sem grupo, jogo, valor ou chave Pix. A produção ficou com 3 perfis, um deles excluído.

### 9.15 Migrações e Edge Function da etapa A da fatia 7 (01/12/2026)

**Feitas em 01/12/2026**, pelo agente. A produção tinha as 38 migrações até a etapa C da fatia 6, com 3 contas (uma excluída no M10), 1 grupo e os 2 jogos de teste, concluídos. A `FCM_SERVICE_ACCOUNT` foi gravada pelo responsável em 30/11/2026 (seção 7).

- Ensaio da seção 9.2: os dois dumps foram rodados pelo responsável, com `!`, porque o modo automático do agente barra o `supabase db dump --linked` (a cópia tem dados pessoais). Banco local na versão `20261130120100`, sem seed, com a carga de `data-local.sql` (o dump sem os 25 blocos `COPY` vazios, como na seção 9.6). As migrações `20261130130000` (`notifications_rls`) e `20261130130100` (`create_notification_functions`) aplicaram sem erro, os 1048 testes pgTAP passaram, e as contagens ficaram iguais antes e depois (3 contas, 3 identidades, 3 perfis, 3 linhas privadas, 6 aceites, 1 grupo, 1 membro, 1 pedido de entrada, 2 jogos, 3 passagens, 2 admins, 2 linhas de histórico de limite, 1 valor, 7 eventos de valor, 3 comprovantes, 12 notificações, todas não lidas, nenhuma preferência, nenhum aparelho e 3 linhas de auditoria), sem nenhuma tabela sem RLS. A `notification_preferences` estava vazia, então a troca da coluna `type` por `category` não tinha linha a converter.
- `supabase functions deploy send-push`, com `verify_jwt = false`, antes do `db push`: a função já existia quando a migração passou a pedir o push. Sem o cabeçalho `x-internal-key` ou com uma chave errada, a função responde `401 NOT_AUTHENTICATED`.
- `supabase db push --dry-run` listou só essas duas, sem seed nem roles, e o `supabase db push` as aplicou.
- **Caminho do push:** sem nenhum aparelho registrado na produção, `select private.request_send_push(<a última notificação>)` chegou à função pelo `pg_net`, e o `net._http_response` registrou `200` com `{"sent":0,"failed":0,"tokens_removed":0}`: a chave do Vault é a mesma do `secrets`. A leitura da `FCM_SERVICE_ACCOUNT` e o envio ao FCM só rodam com um aparelho registrado, no M11.
- Conferência: 40 migrações, nenhuma tabela sem RLS, as 7 políticas de `notifications` (2), `device_tokens` (2) e `notification_preferences` (3), `notifications` na publicação `supabase_realtime`, `register_device_token` para `authenticated` e não para `anon`, `private.emit_notification` e `private.request_send_push` sem `execute` para `authenticated`, o `project_url` e a `internal_function_key` no Vault e as mesmas 2 tarefas do `pg_cron`. Advisors de segurança: o INFO de RLS sem política caiu para 2 tabelas (`audit_log`, por desenho, e `scheduled_notifications_log`, da etapa B), o WARN `authenticated_security_definer_function_executable` em 32 funções (a `register_device_token` entra por desenho) e os mesmos WARN de Auth.
- **M11 em 01/12/2026**, pelo agente, no celular do responsável, por depuração sem fio, com o build da produção feito na máquina do Flutter 3.47.7 e instalado por cima (`adb install -r`, mesma chave do M10). No celular estava a segunda conta de teste, a que nasceu no M10 com o mesmo Google, ainda fora do grupo. Ao abrir, o app pediu a permissão de notificação e, com **Permitir**, registrou o token em `device_tokens`. O admin do "Vôlei Fox" não entrou num segundo aparelho: as ações dele rodaram pelas próprias funções de regra (`decide_join_request`, `create_game`, `update_game`, `cancel_game`), com a sessão do admin simulada no SQL (`request.jwt.claims` com o `sub` dele e o papel `authenticated`, como nos testes pgTAP), e cada evento passou pelo caminho de verdade (`emit_notification` → `pg_net` → `send-push` → FCM).
  1. **App fechado** (botão de início, sem forçar a parada): a conta pediu para entrar no grupo pelo código, e o admin aprovou. O push chegou em uns 2 s, no canal `voleiin`, com "Vôlei Fox" e "Sua entrada no grupo foi aprovada." (`copy.md`, 11.1). O `net._http_response` registrou `200` com `{"sent":1,...}`, e a linha ganhou `push_sent_at`. O toque no push abriu o detalhe do grupo e marcou a notificação como lida.
  2. **App aberto:** o admin criou o jogo "Teste M11" (03/12, 3 vagas), e a conta entrou na lista pelo app. O admin mudou o local: apareceu a notificação do sistema no canal `voleiin`, com "Teste M11 (quadra 2) · qui, 03/12" e "O jogo mudou. Confira o local e os horários.", e o detalhe se atualizou sozinho.
  3. **Categoria Jogos desligada** em Perfil → **Notificações** (a linha `games` com `enabled = false` na produção) e o app no fundo: a nova mudança de local entrou no sino, não lida, sem pedido de push (nenhum `net._http_response` novo e `push_sent_at` nulo) e sem nada no celular. A categoria foi religada depois.
  4. **Depois de Sair:** o token saiu de `device_tokens` (nenhum na produção). O admin cancelou o jogo: o `game_cancelled` foi gravado no histórico da conta, sem pedido de push e sem nada no celular.
  - **Observação, fora do escopo da fatia 7:** o ícone pequeno da notificação, na barra de status e na gaveta, é o logo do Flutter, porque o app ainda usa o ícone padrão. Nenhum documento define o ícone do app nem o da notificação.
  - A produção ficou com o jogo "Teste M11" cancelado e a segunda conta de teste no "Vôlei Fox" como membro.

### 9.16 Migração da etapa B da fatia 7 (01/12/2026)

**Feita em 01/12/2026**, pelo agente. A produção tinha as 40 migrações até a etapa A da fatia 7, com 3 contas (uma excluída no M10), 1 grupo, os jogos "Teste M06" e "Teste M09", concluídos, e o "Teste M11", cancelado.

- Ensaio da seção 9.2: desta vez, o modo automático deixou o agente rodar os dois `supabase db dump --linked`. Banco local na versão `20261130130100`, sem seed, com a carga de `data-local.sql` (o dump sem os 24 blocos `COPY` vazios, como na seção 9.6). A migração `20261201120000` (`create_scheduled_notifications`) aplicou sem erro, os 1087 testes pgTAP passaram, e as contagens ficaram iguais antes e depois, também depois dos testes (3 contas, 3 identidades, 3 perfis, 3 linhas privadas, 6 aceites, 1 grupo, 2 membros, 2 pedidos de entrada, 3 jogos, 5 passagens, 3 admins, 3 linhas de histórico de limite, 1 valor, Pago, 7 eventos de valor, 3 comprovantes, 17 notificações, 16 não lidas, 1 preferência, nenhum aparelho, nenhuma linha no log dos lembretes e 3 linhas de auditoria), sem nenhuma tabela sem RLS. Numa transação desfeita, `send_game_reminders()` e `send_charge_reminders()` devolveram 0 com os dados da produção: nenhum jogo Aberto ou Confirmado e nenhum valor Pendente.
- `supabase db push --dry-run` listou só essa, sem seed nem roles, e o `supabase db push --linked` a aplicou. Nenhuma Edge Function nova.
- Conferência: 41 migrações, nenhuma tabela sem RLS, as 5 tarefas do `pg_cron` (`auto-complete-due-games` e `send-game-reminders` em `*/5 * * * *`, `send-charge-reminders-morning` em `0 12 * * *`, `send-charge-reminders-evening` em `0 23 * * *` e `storage-cleanup` em `0 7 * * *`), `send_game_reminders` e `send_charge_reminders` sem `execute` para `authenticated` e `anon`, e o log dos lembretes vazio. Advisors de segurança iguais aos da seção 9.15: o INFO de RLS sem política em `audit_log` e `scheduled_notifications_log`, por desenho, o WARN `authenticated_security_definer_function_executable` nas mesmas 32 funções e os mesmos WARN de Auth.
- **M12 em 02/12/2026**, pelo agente, no celular do responsável, com o build da produção feito nesta data (`specs/013-notificacoes-etapa-b/tasks.md`, T012). Dois jogos de teste do "Vôlei Fox", "Teste M12 lembrete" e "Teste M12 cobrança", criados pelo admin com `create_game`, com a conta de teste entrando por `join_game` (sessões simuladas no SQL, como no M11), e concluídos à mão. A lista colada no WhatsApp, o lembrete do prazo (10:00) e o de início (10:30) com push, as duas conclusões com um aviso cada e a cobrança das 20:00 conferidos: a linha `charge_reminder` em `notifications` e em `scheduled_notifications_log`, "Você tem R$ 35,00 a pagar em 2 jogos.", push às 20:00:05, a `send-push` com 200 e `sent` 1, e a notificação no celular, lida pelo `dumpsys notification`, sem captura de tela. Os dois jogos e os dois valores Pendentes ficam na produção, como os dos Mxx anteriores. **A fatia 7 está concluída.**

### 9.17 Migração da fatia 8 (03/12/2026)

**Feita em 03/12/2026**, pelo agente, no *branch* `fatia-8/validacao`. A produção tinha as 41 migrações até a etapa B da fatia 7, com 3 contas, 1 grupo, 5 jogos de teste dos Mxx e 10 linhas no log dos lembretes, do M12.

- Ensaio da seção 9.2, com os dois `supabase db dump --linked` rodados pelo agente. Banco local na versão `20261201120000`, sem seed, com a carga de `data-local.sql` (o dump sem os 22 blocos `COPY` vazios, como na seção 9.6). As migrações `20261202130000` (`games_invite_code_privilege`) e `20261202130100` (`create_game_invite_functions`) aplicaram sem erro. O primeiro `supabase test db` falhou com 221 testes: quinze arquivos pgTAP apagavam os jogos sem apagar o `scheduled_notifications_log`, que agora tinha linhas. Corrigida a base desses arquivos, os 1143 testes passaram. As contagens das 22 tabelas de `public` e de `auth.users` e `auth.identities`, e os códigos de convite dos 5 jogos, ficaram iguais antes da migração, depois dela e depois dos testes, sem nenhuma tabela sem RLS.
- `supabase db push --dry-run` listou só as duas, sem seed nem roles, e o `supabase db push --linked` as aplicou. O app instalado antes da fatia 8 não lê `games.invite_code` (as consultas de `games` citam as colunas), então nada quebra até o build novo. Depois, `supabase functions deploy preview-invite`, que responde `401 NOT_AUTHENTICATED` sem login.
- Conferência: 43 migrações, nenhuma tabela sem RLS, `games.invite_code` sem `select` para `authenticated` e `anon`, `get_game_invite` e `regenerate_game_invite` com `execute` só para `authenticated`, `join_game(uuid, text)` e `join_waitlist(uuid, text)` e as 5 tarefas do `pg_cron`. Advisors de segurança iguais aos da seção 9.16, com o WARN `authenticated_security_definer_function_executable` em 34 funções: as 32 de antes mais `get_game_invite` e `regenerate_game_invite`.
- A página `convite.voleiin.com.br` já estava no ar (seção 10.1).
- **M13 em 03/12/2026**, pelo agente, com o build da produção feito nesta data nesta máquina (`flutter build apk --release --dart-define-from-file=env/prod.json`, *commit* `df1c099`), assinado com a chave de debug do `assetlinks.json` e instalado por cima no celular do responsável (motorola edge 60 pro, Android 16, depuração sem fio), sem perder a sessão da segunda conta de teste. `pm get-app-links br.com.voleiin` mostrou `convite.voleiin.com.br: verified` no celular e no emulador da API 36. O admin criou o avulso "Teste M13" (`0488de9a-…`, 15:30 às 15:40, R$ 20,00, 4 vagas) com `create_game`, pela sessão simulada no SQL, como no M11 e no M12. O link, mandado no WhatsApp do celular para a conversa do próprio responsável (com a prévia "Convite do VoleiIn" que o WhatsApp tirou da página), abriu o app direto na prévia, sem seletor; **Entrar na lista** pôs a conta em 2º, e o detalhe abriu com o botão Convidar. Depois do `regenerate_game_invite` do admin, o link antigo, tocado no WhatsApp, abriu o Convite inválido. No emulador, `am start -a android.intent.action.VIEW -d <link>`, sem o pacote, abriu o app, no login com o aviso do convite (sem sessão); sem o app, o Chrome mostrou a página do jogo com o botão da Play e a frase de tocar de novo, sem o código, e a do grupo com o código; o Firefox do computador, o aviso de Android. O admin concluiu o jogo às 15:41: a conta ficou com R$ 5,00 Pendentes (R$ 20,00 por 4 vagas, o recebedor cobre as vazias), e o push "Jogo concluído. Sua parte: R$ 5,00." chegou ao celular. O jogo e o valor ficam na produção, como os dos Mxx anteriores. **A fatia 8 está concluída.**

### 9.18 Limpeza e conferência da produção, sessão L3 (09/12/2026)

**Feita em 09/12/2026**, pelo agente, com a autorização do responsável (D4 do `plano-lancamento.md`). Fica: o schema, o Vault, os segredos das Edge Functions e as tarefas do `pg_cron`.

1. **Dump antes**, como no passo 1 da seção 9.2, numa pasta com a data: `~/voleiin-dumps/2026-12-09-antes-da-limpeza/` (`schema.sql` e `data.sql`, com 156 linhas em `public` e 3 contas). O Docker precisa estar ligado (`sudo systemctl start docker`).
2. **Banco**, numa transação: `truncate ... restart identity cascade` das 20 tabelas de `public` (nenhuma tem dado de configuração: os `insert` das migrações estão dentro de funções) e `delete from auth.users`, que leva as identidades e as sessões. O `truncate` não dispara as *triggers* de `DELETE` de `game_admins` e `group_members`.
3. **Arquivos:** `supabase storage rm --linked --experimental --yes -r ss:///<bucket>/` apaga os arquivos **e o próprio bucket** (a saída traz `buckets_deleted`). Aconteceu nesta limpeza: os dois buckets foram recriados com o mesmo `insert` da migração `20261111121200_create_storage_buckets` (privados, 2 MB e 10 MB, com os tipos dela), e as 9 políticas de `storage.objects` não foram afetadas. Um arquivo de teste subiu e foi apagado sem `-r`, com os buckets intactos. Da próxima vez, apague arquivo por arquivo, ou recrie os buckets logo depois.
4. **Conferência:** 0 linhas em `public`, 0 em `auth.users`, `auth.identities` e `auth.sessions`, 0 arquivos, 2 buckets, 5 tarefas ativas no `pg_cron` e os 2 segredos do Vault.

**Conferência final** (5.5 do `plano-lancamento.md`), no mesmo dia, antes da limpeza:

- As 43 migrações da produção iguais às do repositório.
- As 4 Edge Functions sem mudança de código depois do último deploy de cada uma (`storage-cleanup` v2, `preview-invite` v6, `process-receipt` v4 e `send-push` v1).
- As 5 tarefas do `pg_cron` ativas e `project_url` e `internal_function_key` no Vault.
- Nenhuma tabela de `public` sem RLS; os dois buckets privados, com as 9 políticas só para `authenticated`.
- O WARN `authenticated_security_definer_function_executable`, refeito por consulta (o MCP do Supabase não carregou nesta sessão): 34 funções `security definer` de `public` executáveis por `authenticated`, nenhuma por `anon`, e todas com o contrato no `contratos-api.md` (quem chama, erros e efeitos). Todas por desenho: nenhuma perdeu o `execute`.

**Segurança** (5.6):

- `gitleaks` 8.30.1 (binário do GitHub, conferido pelo *checksum*) no histórico inteiro (198 *commits*): 6 achados, todos sem segredo. As chaves do Firebase em `google-services.json` e `firebase_options.dart` são identificadores públicos (CLAUDE.md, "Nunca faça"); os outros 4 são o número de autenticação inventado de um comprovante de teste (`scripts/receipt-fixtures.py`) e o UUID de exemplo usado como chave Pix aleatória no seed e num teste pgTAP.
- O `.gitignore` cobre `.env`, `supabase/.env`, `supabase/functions/.env`, `app/env/*.json` (menos o `example.json`), `key.properties`, `*.jks` e `*.keystore`.
- Edge Functions: `process-receipt` e `preview-invite` conferem o usuário pelo `getUser`; `send-push` e `storage-cleanup` exigem a `INTERNAL_FUNCTION_KEY`, comparada em tempo constante, e recusam tudo com a chave vazia.
- O `assetlinks.json` tem a chave de release (`C6:D6…`) e a de debug desta máquina (`B1:26…`). A de debug da outra máquina continua faltando; ela só serve aos builds de debug.

**Itens do responsável** (5.5 do `plano-lancamento.md`), conferidos por ele no painel em 09/12/2026, sem nada alterado:

- **Auth, *rate limits*:** e-mails, 30 por hora; login e cadastro (contados juntos), 30 a cada 5 minutos por IP; verificação de código, 30 a cada 5 minutos por IP; renovação de *token*, 150 a cada 5 minutos por IP; intervalo mínimo de 60 segundos entre e-mails ao mesmo usuário. Os demais (SMS, anônimo, Web3) nos padrões, sem uso.
- **Auth, SMTP:** ligado, `smtp.resend.com`, porta 587, usuário `resend`, remetente `nao-responda@mail.voleiin.com.br` com o nome "VoleiIn".
- **Auth, modelos:** os três (confirmação, recuperação e troca de e-mail) com `{{ .Token }}` no assunto e no texto, validade de 1 hora e código de 6 dígitos (ADR 0017).
- **Auth, provedores:** Email ligado, com a confirmação obrigatória; Google ligado, com o cliente web e o segredo. O "Skip nonce checks" ligado é o da seção 6.2: o app não envia *nonce* no `signInWithIdToken`.
- **Senha vazada:** "Prevent use of leaked passwords" só existe no plano Pro. **Risco aceito** (decisão de 09/12/2026): a senha continua com o mínimo do Auth, e o login com Google não depende dela.
- **Resend:** o teste de entrega em Outlook e Hotmail não foi feito (decisão do responsável, 09/12/2026). O código chegou ao Gmail no teste do "Esqueci a senha" do mesmo dia, e o DNS confere: DKIM em `resend._domainkey.mail`, SPF e MX em `send.mail` e DMARC `p=reject` na raiz, que vale para o subdomínio. Quem não receber o código escreve para o `contato@` (`release.md`, seção 8).
- **Claude API:** saldo de US$ 4,96, recarga automática desligada e o alerta de US$ 4 ativo.
- **Registro.br:** renovação automática ligada.

## 10. Domínio, e-mail e convites

| Item | Valor | Observação |
|------|-------|------------|
| Domínio | `voleiin.com.br`, registrado no Registro.br | O registro vence em **26/10/2027**, com renovação automática, ligada em 09/12/2026 (seção 9.18). Vencido, o e-mail para e o login por e-mail cai junto. O DNS está na Cloudflare desde 09/12/2026 (D13, seção 10.2), com o DNSSEC |
| E-mail | Remetente `nao-responda@mail.voleiin.com.br`, pelo Resend. Contato `contato@voleiin.com.br`, encaminhado ao Gmail do responsável pelo Email Routing da Cloudflare (D3, seção 10.2) | DMARC do domínio em `p=reject` |
| Convites | `convite.voleiin.com.br`, no Cloudflare Pages (fatia 8) | `/.well-known/assetlinks.json` com o SHA-256 da chave de debug de cada máquina e da chave de release (seção 10.1) |
| Textos legais | `voleiin.com.br/termos`, `/privacidade` e `/excluir-conta`, no mesmo projeto do Cloudflare Pages (D9) | Os textos vêm de `docs/legal/` (`docs/legal/README.md`) |

### 10.1 Página de convite (fatia 8)

**Feito pelo responsável, depois do *merge* da sessão 3 (que cria a pasta `web/`) e antes da sessão 4** (decisão de 02/12/2026). O DNS de `voleiin.com.br` é o do Registro.br (os servidores `b.sec.dns.br` e `c.sec.dns.br`, conferidos em 02/12/2026), então a Cloudflare entra só pelo CNAME do subdomínio, sem mover o DNS do domínio (`stacks.md`, 8.1). Nenhum segredo: o Cloudflare Pages lê o repositório pela integração com o GitHub.

1. Criar a conta na Cloudflare (`dash.cloudflare.com`), no plano grátis, se ainda não houver.
2. Em **Workers & Pages** → **Create** → **Pages** → **Connect to Git** (a tela de criação abre em Workers; o Pages fica no link *Looking to deploy Pages? Get started*, no pé da página. Um Worker não serve: o domínio próprio dele exige o DNS do domínio na Cloudflare, e o build roda `npx wrangler deploy`), autorizar o GitHub e escolher o repositório do VoleiIn. Projeto `voleiin-convite`, *branch* de produção `main`, *framework* **None**, *build command* vazio e *build output directory* `web`.
3. No projeto, em **Custom domains**, adicionar `convite.voleiin.com.br`. A Cloudflare mostra o destino do CNAME, `voleiin-convite.pages.dev`.
4. No Registro.br (`registro.br` → o domínio → **DNS** → **Editar zona**), criar o registro **CNAME** com o nome `convite` e o destino `voleiin-convite.pages.dev`. Os registros do Resend (`mail`) não mudam.
5. Esperar a Cloudflare mostrar o domínio como ativo, com o certificado. Depois o agente confere: `curl -sI https://convite.voleiin.com.br/.well-known/assetlinks.json` responde 200, com `content-type: application/json` e sem redirecionamento, e `https://convite.voleiin.com.br/j/JogoAvulso01` responde 200 com a página.

**Feito em 03/12/2026.** O responsável ligou o GitHub à Cloudflare e o agente criou o projeto Pages pelo MCP da Cloudflare (`claude mcp add --transport http cloudflare https://mcp.cloudflare.com/mcp`, autenticado por `/mcp`), com a prévia por *branch* desligada (`preview_deployment_setting: none`): só o `main` publica. O primeiro deploy (`cab9ef2`) respondeu 200 em `voleiin-convite.pages.dev`, e o responsável criou o CNAME no Registro.br. O domínio ficou ativo no mesmo dia, com o certificado da Google Trust Services: `assetlinks.json` (`application/json`), `/j/JogoAvulso01`, `/g/VoleiQuinta1` e `/invite.js` respondem 200 em `convite.voleiin.com.br`, sem redirecionamento. Um Worker criado antes por engano foi apagado pelo responsável no painel: o modo automático barra a exclusão de recursos da Cloudflare pelo agente.

**Impressões digitais do `assetlinks.json`** (`web/.well-known/assetlinks.json`), uma por chave que assina o app. Não são segredo: identificam a chave pública.

| Chave | Como obter | Quando |
|-------|------------|--------|
| Debug de cada máquina (o build da produção também é assinado com ela, `app/android/app/build.gradle.kts`) | `keytool -list -v -keystore ~/.android/debug.keystore -alias androiddebugkey -storepass android -keypass android \| grep SHA256` | Sessão 3: o agente põe a da máquina em que estiver. A da outra máquina vem do mesmo comando, rodado nela pelo responsável ou numa sessão do agente nela, antes do M13 no celular |
| Chave de release, a mesma que a Google Play usa (`release.md`, seção 3) | `keytool -list -v -keystore <arquivo .jks> -alias <alias> \| grep SHA256`, rodado pelo responsável (pede a senha) | Sessão L3 do lançamento, antes da primeira versão no Firebase |

- O app ainda não está na Google Play: até a fase da Play, a página troca o botão da loja pela frase de que o app está em teste (`telas.md`, 11.6). O M13 conferiu só que o botão levava ao endereço certo.
- Cada mudança no `assetlinks.json` vai para a `main` por PR, e o Cloudflare Pages publica no *merge*. O Android guarda a verificação: depois de trocar o arquivo, `adb shell pm verify-app-links --re-verify br.com.voleiin` refaz a conferência no aparelho.

### 10.2 DNS na Cloudflare, domínio raiz e contato (lançamento)

**Por quê** (D13 do `plano-lancamento.md`): o Cloudflare Pages só aceita o domínio raiz, e o Email Routing só funciona, com o domínio como zona da Cloudflare, com os nameservers dela. O Registro.br continua como registrador: só os nameservers mudam. Sem custo.

**O que existe hoje no Registro.br** (conferido pelo agente em 08/12/2026 com `dig`, de novo antes da troca, com o DS do DNSSEC ainda no `.br`; os valores estão no painel do Registro.br e no do Resend):

| Nome | Tipo | Para quê | Na Cloudflare |
|------|------|----------|---------------|
| `voleiin.com.br` | TXT | SPF `v=spf1 -all` (o domínio raiz não envia e-mail) | Copiar; o Email Routing o troca pelo SPF dele (passo 7) |
| `_dmarc.voleiin.com.br` | TXT | DMARC `p=reject` | Copiar |
| `send.mail.voleiin.com.br` | CNAME | Retorno e SPF do Resend | Copiar **sem proxy** (nuvem cinza) |
| `resend._domainkey.mail.voleiin.com.br` | TXT | DKIM do Resend | Copiar |
| `rsend.mail.voleiin.com.br` | CNAME | Rastreamento do Resend (`rsend-sae1.forge.rmta.net`); só apareceu no **Editar zona**, em 09/12/2026 | Copiar **sem proxy** |
| `convite.voleiin.com.br` | CNAME | Página de convite (`voleiin-convite.pages.dev`) | Copiar; pode ficar com proxy |

O domínio também tem **DNSSEC** ligado no Registro.br. Trocar os nameservers com o DNSSEC ligado deixa o domínio inteiro sem resolver, inclusive o e-mail do login: ele é desligado antes e religado depois, já com a Cloudflare.

**Feito pelo responsável, com o agente conferindo antes e depois.** Antes de começar, o agente guarda a saída do `dig` de cada nome da tabela; o responsável confere, no **Editar zona** do Registro.br, se há algum registro que não está nela e o copia também.

1. **Cloudflare** → **Add a domain** → `voleiin.com.br`, plano **Free**, configuração completa (*full setup*). A Cloudflare importa os registros que encontra: conferir com a tabela, acrescentar o que faltar e deixar os do Resend sem proxy. Anotar os dois nameservers que ela mostra.
2. **Registro.br** → o domínio → **DNSSEC**: desligar. Esperar o tempo que o painel indicar (o registro DS sai do `.br`). O painel só aceita servidores externos **cerca de 2 horas depois** ("os servidores DNS do domínio se encontram em transição"), o tempo de o DS antigo sair dos caches.
3. **Registro.br** → o domínio → **DNS** → **Alterar servidores DNS**: os dois nameservers da Cloudflare, no lugar de `b.sec.dns.br` e `c.sec.dns.br`.
4. Esperar a Cloudflare mostrar o domínio como **Active** (de minutos a algumas horas).
5. **O agente confere:** `dig NS voleiin.com.br` com os nameservers da Cloudflare; cada nome da tabela com o mesmo valor de antes; `convite.voleiin.com.br/.well-known/assetlinks.json` e `/j/JogoAvulso01` com 200, sem redirecionamento; e um código de confirmação de verdade chegando (recuperar a senha de uma conta de teste no app da produção). Se o e-mail não chegar, comparar os registros do Resend no painel dele, que mostra o que falta.
6. **DNSSEC de volta:** na Cloudflare, **DNS** → **Settings** → **DNSSEC** → ligar, e copiar os dados do registro DS para o **DNSSEC** do Registro.br.
7. **Contato (D3):** na Cloudflare, **Email Routing** → ativar; endereço `contato@voleiin.com.br`, destino o Gmail do responsável (a Cloudflare manda um e-mail de confirmação ao destino). A Cloudflare acrescenta os MX do domínio raiz e pede para trocar o SPF raiz pelo dela: aceitar, ficando um SPF só. O agente confere com um e-mail de outro endereço para o `contato@`.
8. **Domínio raiz no Pages (D9):** depois do *merge* das páginas de `web/` (sessão L2), no projeto `voleiin-convite` → **Custom domains** → `voleiin.com.br`. A Cloudflare cria o registro sozinha, porque a zona é dela. O agente confere `voleiin.com.br/termos`, `/privacidade` e `/excluir-conta` com 200.

**Feito em 09/12/2026.** O agente guardou o `dig` de cada nome (pelo `@1.1.1.1`: o resolvedor local desta máquina não responde) e criou a zona pela API da Cloudflare (MCP), em vez do passo 1 no painel, sem importar registros: os cinco da tabela e o `rsend.mail`, que o responsável achou no **Editar zona**. Os nameservers da zona são `dell.ns.cloudflare.com` e `rob.ns.cloudflare.com`. O responsável desligou o DNSSEC às 10:30 (horário de Fortaleza), esperou as 2 horas do painel e trocou os servidores; a zona ficou **Active** às 12:35. Na conferência (passo 5), os sete nomes responderam com os valores de antes, o `assetlinks.json` e o `/j/JogoAvulso01` com 200, sem redirecionamento, e o código de **Esqueci a senha** chegou pelo app da produção. O agente ligou o DNSSEC na Cloudflare (DS `2371 13 2 AF90E3F4…43DCBBD0`), o responsável cadastrou o Keytag e o Digest no Registro.br (o formulário dele só pede os dois), e o 1.1.1.1 e o 8.8.8.8 validaram a cadeia. O domínio raiz entrou no Pages pela API, que não cria o registro sozinha: o agente criou o CNAME do raiz para `voleiin-convite.pages.dev`, com proxy (a Cloudflare o achata), e `/termos`, `/privacidade` e `/excluir-conta` responderam 200. No passo 7, também pela API: o destino é o Gmail do responsável, confirmado por ele pelo link da Cloudflare (a regra só pode ser criada depois da confirmação); a ativação no domínio raiz é `POST /zones/{zone}/email/routing/enable` (a rota `/email/routing/dns` com `name` só aceita subdomínio); o SPF raiz virou `v=spf1 include:_spf.mx.cloudflare.net ~all`, com os três MX `route1` a `route3.mx.cloudflare.net` e o DKIM `cf2024-1._domainkey`; a regra é `contato@voleiin.com.br` → o Gmail, e o *catch-all* fica desligado (os outros endereços são descartados). Um e-mail de outro endereço para o `contato@` chegou ao Gmail. O DMARC e os registros do Resend não mudaram.

- **Responder ao contato:** a resposta pelo Gmail sai do endereço pessoal do responsável. Para responder como `contato@`, o **Enviar e-mail como** do Gmail precisa de um SMTP para o domínio raiz (o Resend, com `voleiin.com.br` verificado nele); fica para depois, se for preciso.
- O `stacks.md`, 8.1, e a seção 10.1 descrevem o CNAME no Registro.br da fatia 8: depois desta seção, o registro vive na Cloudflare.

## 11. Problemas comuns

| Sintoma | Causa | O que fazer |
|---------|-------|-------------|
| `flutter analyze` termina com `FormatException: Unexpected end of input` | Acento no caminho do projeto | Use `dart analyze` |
| Login com Google volta com erro, e o `logcat` mostra `UNREGISTERED_ON_API_CONSOLE` | SHA-1 da máquina não cadastrado | Seção 6; espere uns dez minutos depois de cadastrar |
| O app no emulador não alcança o Supabase | `SUPABASE_URL` com `127.0.0.1` ou `localhost` | Use `http://10.0.2.2:54321` |
| `supabase start` falha por porta ocupada | Outro projeto Supabase rodando | `supabase stop --all` |
| Aparece uma **pasta** com nome `.html` em `supabase/templates/` | O Docker cria uma pasta quando o arquivo citado no `config.toml` não existe | Apague a pasta e crie o arquivo de template |
| `ProjectPausedError` | Produção pausada por falta de uso | Reative pelo painel (seção 9.1) |
| O emulador fecha sozinho durante o build do Gradle, e o log tem `process_memory.cc` e `short read` | Falta de memória com GPU do computador | Abra o emulador por `scripts/emulator.sh`, que usa `-gpu swiftshader_indirect` (seção 3.1) |
| A sessão gráfica cai e volta à tela de login, sem reiniciar; `journalctl -u systemd-oomd` mostra `Killed ... org.gnome.Shell ... due to memory pressure` | Memória esgotada por emulador, build e testes ao mesmo tempo | Siga a seção 3.1: scripts, um comando pesado por vez, swap de 8 GB |
| `flutter test integration_test` instala o app, o app abre no emulador e nada mais sai no terminal | O *runner* do teste perde a conexão com o aparelho logo depois do boot (visto na imagem Google Play de API 36, com a memória da máquina cheia) | Encerre o `flutter test` e o emulador, abra o emulador de novo, espere uns 20 s depois do boot e rode com `timeout 900` na frente |
| `adb: more than one device/emulator` | Celular ligado por USB ou Wi-Fi além do emulador | Desligue o celular do `adb`; os scripts escolhem o primeiro emulador. Fora deles, passe `-d emulator-5554` ao `flutter test` e `-s emulator-5554` ao `adb` |
| `permission denied` no Docker | Usuário fora do grupo `docker`, ou sessão não reaberta | `sudo usermod -aG docker $USER` e reabrir a sessão |
| Erro de geração (`*.freezed.dart` ou `*.g.dart` não encontrado) | `build_runner` não rodou | `dart run build_runner build --delete-conflicting-outputs` |
| `dart analyze` acusa getters do `AppLocalizations` que não existem (ex.: `groupsCreate`), depois de um `git pull` | Os arquivos gerados do l10n e do `build_runner` ficam fora do Git e estão velhos nesta máquina | `flutter pub get` e `dart run build_runner build --delete-conflicting-outputs`, em `app/` |
| Uma Edge Function local responde `Function not found` ou 503 (o `preview-invite` dos testes Deno falha do Q01 ao Q07), e `supabase status` lista `supabase_edge_runtime_VoleiIn` entre os parados | O container do Edge Runtime foi criado antes da função existir (visto ao trocar de máquina) e o `supabase start` não o recriou | `supabase stop` e `supabase start`, ou `supabase functions serve` num terminal à parte |
| `deno test` falha com `Missing SUPABASE_PUBLISHABLE_KEY, SUPABASE_SECRET_KEY or SUPABASE_JWT_SECRET` | Falta uma das variáveis que o CI passa | Exporte `SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEY`, `SUPABASE_SECRET_KEY` e `SUPABASE_JWT_SECRET` a partir de `supabase status -o env` (`API_URL`, `PUBLISHABLE_KEY`, `SECRET_KEY`, `JWT_SECRET`) |
| Numa máquina nova, o primeiro `scripts/integration-test.sh` termina com `No tests ran` depois de uns 15 min de `assembleDebug` | O primeiro build do Gradle baixa e converte todas as dependências (visto em 25/11/2026: 13 a 14 min com o emulador aberto) e passa do `timeout 900` do script | Rode de novo: o segundo build aproveita o cache e leva 1 a 2 min |
| O teste de integração para no `setUpAll` com `Missing --dart-define values: GOOGLE_WEB_CLIENT_ID` | O `app/env/local.json` desta máquina está sem o ID do cliente web do Google | Copie o valor da outra máquina (seção 6.2). Só para fluxos sem login com Google, qualquer texto não vazio passa da conferência |
| `scripts/integration-test.sh` recusa por memória logo depois de outra rodada | O daemon do Gradle da rodada anterior continua com uns 3 GB | `./gradlew --stop` em `app/android` e rode de novo |
| `flutter build apk` ou `scripts/integration-test.sh` para em `Please set the JAVA_HOME variable` | O JDK desta máquina fica em `~/development`, fora do `PATH` dos shells não interativos | `export JAVA_HOME="$HOME/development/jdk-21.0.13.1+2" PATH="$JAVA_HOME/bin:$PATH"` antes do build. Só nessa máquina: na do Flutter 3.47.7, o `.zshrc` já define o `JAVA_HOME` (`/usr/lib/jvm/jdk-21.0.12-oracle-x64`), e esse `export` o troca por um caminho que não existe, com o mesmo erro (visto em 02/12/2026) |
| O build para em `Failed to find target with hash string 'android-37'`, logo depois de o Gradle instalar a `Android SDK Platform 37.0` | Com `compileSdk = 37`, o AGP 9.1.0 procura o `android-37`, mas o pacote da API 37 é o `platforms;android-37.0` (visto em 30/11/2026) | Corrigido no `app/android/app/build.gradle.kts`, que pede `release(37) { minorApiLevel = 0 }`. Se voltar, confira se o `compileSdk` ainda tem o `minorApiLevel` |
| `flutter build apk` para em `Android Gradle Plugin version 9.1.0 is lower than Flutter's minimum supported version ... 9.1.1` | O Flutter 3.50 exige um AGP mais novo que o do projeto. O CI usa o `stable` do momento, e o primeiro `release.yml` falhou assim em 09/12/2026 | Corrigido em 09/12/2026: o `app/android/settings.gradle.kts` pede o AGP 9.1.1. Se voltar com outra versão, suba o AGP para a mínima que a mensagem pede |
| O APK do `release.yml` instala, mas fica parado na tela de abertura, e o `logcat` mostra `Missing --dart-define values: SUPABASE_PUBLISHABLE_KEY, GOOGLE_WEB_CLIENT_ID` | Os *secrets* `PROD_SUPABASE_PUBLISHABLE_KEY` e `GOOGLE_WEB_CLIENT_ID` foram gravados vazios (visto em 09/12/2026; no log do job, a variável aparece vazia em vez de `***`) e a conferência do workflow não barrou o build, porque o `bash -e` não para no primeiro comando de um `a && b` | Corrigido em 09/12/2026: o workflow confere cada *secret* numa linha e para com erro. Para gravar de novo, use os valores do `app/env/prod.json` (a chave publicável `default` do projeto e o `client_id` de `[auth.external.google]` do `supabase/config.toml`): `gh secret set PROD_SUPABASE_PUBLISHABLE_KEY --body "$(jq -r .SUPABASE_PUBLISHABLE_KEY app/env/prod.json)"`, e o mesmo para o `GOOGLE_WEB_CLIENT_ID` |
| O seletor do Google abre, a conta é escolhida, aparece o consentimento e o app volta ao login. O `logcat` mostra `28444: Developer console is not set up correctly` | O `env/prod.json` foi gerado a partir de um `local.json` com o `GOOGLE_WEB_CLIENT_ID` de mentira (ver a linha do `setUpAll` acima) | Use no `env/prod.json` o `client_id` de `[auth.external.google]` do `supabase/config.toml` |
| `adb pair` falha com `protocol fault (couldn't read status message)` | O ip:porta digitado não é o do serviço de pareamento aberto no celular | `adb mdns services` mostra o endereço certo, na linha `_adb-tls-pairing._tcp`; a de `_adb-tls-connect._tcp` é a de `adb connect` |
| `adb install -r` recusa com `INSTALL_FAILED_UPDATE_INCOMPATIBLE` | O app instalado foi assinado pela chave de debug de outra máquina | `adb uninstall br.com.voleiin` e instale de novo. A sessão do aparelho se perde |
| `supabase test db` falha em quase todos os arquivos com `violates foreign key constraint "scheduled_notifications_log_game_id_fkey"`, e o total de testes cai (visto em 03/12/2026: 221 de 1.143) | Corrigido em 03/12/2026: quinze arquivos pgTAP apagavam os jogos sem apagar o `scheduled_notifications_log`, que o `pg_cron` local enche a cada 5 minutos | Se voltar, confira se o arquivo novo apaga o log antes dos jogos, como os outros |
| O deploy da página de convite na Cloudflare falha com `Invalid _redirects configuration` e `Infinite loop detected in this rule` (erro 100324) | Uma regra do `web/_redirects` aponta para `/index.html`, que a Cloudflare reescreve para `/` | Use o destino `/` (`/j/* / 200`), como no WP05 |
| `supabase storage rm -r ss:///<bucket>/` some com o bucket, e o envio de foto ou de comprovante passa a falhar | O `-r` na raiz do bucket apaga os arquivos e o bucket (a saída mostra `buckets_deleted`; visto em 09/12/2026, na limpeza da L3) | Rode de novo o `insert` da migração `20261111121200_create_storage_buckets` no banco (as políticas continuam). Para limpar, apague os arquivos sem o `-r` na raiz |
| `supabase db reset` termina com `DbSetupError` (`error running container: exit 1`), e o teste seguinte falha no login com `Database error querying schema` | Falha passageira do CLI ao recriar o banco (visto em 26/11/2026, entre rodadas do L25) | Rode o `db reset` de novo e só abra o teste quando ele terminar com `Finished supabase db reset` |
