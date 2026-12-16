# Release e Plano de Volta

> Decisões de 03/12/2026 (D1 a D12) e 08/12/2026 (D13 a D16), no `plano-lancamento.md`, seção 3. Base: `plan-docs.md` (6.3), `stacks.md` (seções 10 e 13), `setup.md` (seções 5, 7, 9 e 10) e ADR 0011.
> Este documento diz **como uma versão sai**: do *commit* ao aparelho do testador, e como voltar quando algo dá errado. O que falta fazer antes da primeira versão está no `plano-lancamento.md`.

## 1. Canais

| Fase | Canal | Quem recebe | Como atualiza |
|------|-------|-------------|---------------|
| **Agora** (D1) | Firebase App Distribution, grupo `testers` | Até 20 aparelhos, contando o do responsável (conta de distribuição limitada do Android Developer Console) | O testador recebe o e-mail do Firebase e instala pelo App Tester. **Não atualiza sozinho**: cada versão sai com aviso no grupo do WhatsApp (D8) |
| **A partir de janeiro de 2027** | Google Play: teste fechado e, depois, produção | Teste fechado: pelo menos 12 testadores por 14 dias seguidos (conta pessoal nova). Produção: qualquer pessoa | A Play atualiza sozinha. O app da loja instala por cima do app do Firebase, porque os dois são assinados pela mesma chave (seção 3) |

**Promoção:** do Firebase para o teste fechado da Play, a partir de janeiro de 2027, quando o teste fechado do Firebase fechou duas semanas sem bug bloqueante (`plano-lancamento.md`, seção 8). Do teste fechado da Play para a produção, quando o Go/No-Go (`plano-lancamento.md`, seção 9) estiver todo marcado. A produção da Play sai em distribuição gradual (20% e, alguns dias depois, 100%), sem mudança de servidor na mesma semana.

## 2. Versão

O `pubspec.yaml` guarda as duas: `version: <versionName>+<versionCode>`.

- **`versionCode`** sobe 1 a cada build **distribuído** (Firebase ou Play) e nunca se repete, nem entre canais. O Android recusa instalar por cima um `versionCode` menor ou igual.
- **`versionName`** segue `MAJOR.MINOR.PATCH`. A primeira versão distribuída é a `1.0.0`. Correção sobe o PATCH; funcionalidade nova, depois do lançamento, sobe o MINOR. Todo build distribuído tem um `versionName` novo, então o par nunca se repete.
- A versão muda num PR próprio ou no PR da correção, nunca direto no build. O *commit* que gerou o build distribuído ganha a *tag* `v<versionName>` (por exemplo, `v1.0.0`), e a *tag* não se move.
- Build de teste no emulador ou no celular do responsável, que não vai a ninguém, não sobe a versão.

## 3. Chave de release

- **Uma chave só**, gerada pelo responsável (`keytool -genkey`), que assina o app do Firebase e, depois, é enviada à Google Play como chave de assinatura (Play App Signing com a opção de enviar a própria chave). Assim, o testador do Firebase recebe a versão da loja por cima, sem desinstalar e sem perder a sessão.
- **Onde fica:** o arquivo `.jks` e as duas senhas, num gerenciador de senhas e numa cópia fora desta máquina. Nunca no repositório, que é público, nem na conversa com o agente. Na máquina de build, o `app/android/key.properties` aponta para o arquivo; no GitHub, os quatro *secrets* `ANDROID_KEYSTORE_*` (`setup.md`, 5.3). O `.gitignore` já barra `*.jks`, `*.keystore` e `key.properties`.
- **Se a chave se perder:** a Play permite trocar só a chave de *upload*, nunca a de assinatura do app que já está nos aparelhos. Os testadores teriam de desinstalar o app (perdendo a sessão) para receber outro assinado por chave nova, e o `assetlinks.json` e o cliente Android do Google teriam de ser refeitos. Por isso a cópia fora da máquina.
- **O que depende da impressão digital da chave:** o `web/.well-known/assetlinks.json` (SHA-256, `setup.md`, 10.1) e o cliente Android do Google Cloud (SHA-1, `setup.md`, 6.2). Sem eles, o link do convite abre o navegador em vez do app e o login com Google falha.
- **A chave existente** (gerada pelo responsável em 08/12/2026): PKCS12, RSA 4096, *alias* `voleiin`, validade de 10.000 dias, com a senha da chave igual à do arquivo. Impressões digitais, que não são segredo:
  - SHA-1: `FE:C3:D8:B7:56:2F:37:62:9D:5D:EB:9B:2D:0A:C5:8A:4C:C9:9C:C2`
  - SHA-256: `C6:D6:43:81:EA:CA:B5:F4:FF:0F:DE:F1:7A:45:7C:E9:C9:58:1F:43:8C:E7:02:D3:96:B9:25:73:BD:0F:6A:2C`
- **Build de release sem a chave falha.** O `build.gradle.kts` não cai na chave de debug: sem `key.properties` (ou sem as variáveis no CI), o `flutter build apk --release` para com erro.

## 4. Ordem de publicação

Toda mudança que toca o servidor sai nesta ordem, uma etapa só depois de a anterior estar conferida:

1. **Migrações**, com o ensaio (`setup.md`, 9.2) e `supabase db push`, à mão, pelo agente ou pelo responsável (D6).
2. **Edge Functions**, com `supabase functions deploy <nome>`, à mão.
3. **App**, pelo `release.yml` (seção 5).

**Compatibilidade (D8).** Não existe versão mínima obrigatória: depois de cada migração, o app que os testadores já têm continua funcionando. Na prática:

- Coluna, tabela, função ou parâmetro novo entra com valor padrão ou como opcional, e o app antigo, que não o conhece, segue igual.
- Nada que uma versão em uso chama é removido ou renomeado na mesma versão. A remoção é em duas etapas: primeiro sai o app que não usa mais, e só depois de todos os testadores terem atualizado (confirmado no grupo do WhatsApp ou, na Play, pela distribuição de versões do Console) vem a migração que remove.
- Código de erro novo vira, no app antigo, o texto genérico de erro (`arquitetura-app.md`, seção 7): aceitável, mas citado nas notas da versão.

## 5. Uma versão no Firebase, passo a passo

1. **Versão:** PR que sobe `version` no `pubspec.yaml` (seção 2), com o CI verde e o *merge* na `main`.
2. **Servidor primeiro**, se a versão depende de migração ou de função nova (seção 4).
3. **Build:** no GitHub, **Actions** → **release** → **Run workflow**, na `main`. O workflow monta o `env/prod.json` com os *secrets*, assina com a chave de release e publica como artefatos o APK (para o Firebase) e o AAB (para a Play, depois). O artefato é o app, sem dado pessoal.
4. **Conferir o build** antes de mandar a alguém: instalar o APK no celular do responsável, por cima da versão anterior, e abrir o login, a aba Jogos, um push e o link de um convite.
5. **Distribuir:** no console do Firebase, **App Distribution** → enviar o APK → grupo `testers`, com as notas da versão (modelo abaixo). Pela CLI, com o `firebase login` já feito pelo responsável:
   ```bash
   firebase appdistribution:distribute app-release.apk \
     --app <ID do app Android no Firebase, o mobilesdk_app_id do google-services.json> \
     --groups testers --release-notes-file notas.txt
   ```
6. **Tag:** `git tag v<versionName> <commit>` e `git push origin v<versionName>`.
7. **Aviso no grupo do WhatsApp** dos testadores (D8): "Saiu a versão X do VoleiIn. Abra o e-mail do Firebase ou o App Tester e toque em Atualizar." mais as mudanças em uma ou duas linhas.

**Notas da versão** (curtas, em pt-BR, sem termo técnico, `copy.md`, seção 2):

```text
Versão 1.0.1
- Corrigido: <o que a pessoa percebia>
- Novo: <se houver>
```

## 6. Plano de volta

Não se volta versão: corrige-se para a frente.

| O que deu errado | O que fazer |
|------------------|-------------|
| **App** com erro | Corrigir com teste que reproduz o erro e distribuir um `versionCode` maior. Se a correção demora e o erro é grave, distribuir de novo o código da versão anterior **com um `versionCode` maior** (o Android não instala um menor por cima). Na Play, interromper a distribuição gradual no Console |
| **Migração** com erro | Corrigir com **outra migração**. Não há backup (D12): a cópia do ensaio, em `~/voleiin-dumps`, é a única foto do banco antes da mudança, e serve para conferir e recuperar linhas à mão, por migração ou pelas funções do servidor. Migração já aplicada não se edita (`arquitetura-app.md`, 14.1) |
| **Edge Function** com erro | `supabase functions deploy <nome>` a partir da *tag* ou do *commit* anterior (`git worktree` ou `git checkout <commit> -- supabase/functions/<nome>`), e a correção depois, com teste |
| **Tarefa do `pg_cron`** com erro | Desligar sem apagar: `select cron.alter_job(<jobid>, active := false);` (o `jobid` vem de `cron.job`). Religar com `active := true` depois da correção. A mudança de agendamento definitiva vai por migração |
| **Segredo** vazado | Trocar no serviço de origem e gravar o novo (`supabase secrets set`, Vault ou *secrets* do GitHub, `setup.md`, seção 5). A `INTERNAL_FUNCTION_KEY` é trocada no Vault e nos segredos ao mesmo tempo |
| **Leitura de comprovantes** com erro ou sem crédito | O comprovante cai em Em análise e o recebedor confere à mão (`comprovantes-ia.md`). Recarregar o crédito ou trocar o `RECEIPT_MODEL` não pede deploy |

## 7. Antes de cada versão

- [ ] CI verde na `main`: `dart analyze`, `flutter test`, `supabase test db`, `deno test`.
- [ ] Nenhuma tabela sem RLS; advisors de segurança sem nada novo (`get_advisors`).
- [ ] Migrações da produção iguais às do repositório (`supabase migration list --linked`) e Edge Functions na versão da `main`.
- [ ] Nenhum segredo no diff (o repositório é público).
- [ ] Termos: a versão em `docs/legal/` é a de `current_terms_versions()`, e as páginas de `voleiin.com.br` respondem (`docs/legal/README.md`).
- [ ] `convite.voleiin.com.br/.well-known/assetlinks.json` com a impressão digital da chave de release, respondendo 200 sem redirecionamento.
- [ ] Push: a `send-push` responde, e a `FCM_SERVICE_ACCOUNT` é a do projeto `voleiin`.
- [ ] Domínio `voleiin.com.br` em dia no Registro.br (vence em 26/10/2027, `setup.md`, seção 10).
- [ ] Notas da versão escritas e a compatibilidade da seção 4 conferida.

## 8. Incidentes

- **Canais:** o grupo do WhatsApp dos testadores e o `contato@voleiin.com.br` (D3). Quem não consegue entrar no app usa o e-mail.
- **Registro:** cada bug vira uma *issue* no GitHub pelo modelo **Bug do teste** (`.github/ISSUE_TEMPLATE/bug.yml`), **sem dado pessoal**: o repositório é público. Nome, telefone, chave Pix, e-mail e foto de comprovante ficam fora da *issue*; a captura vai com esses dados cobertos.
- **Gravidade e prazo:** a tabela do `plano-lancamento.md`, seção 8. Bloqueante (valor errado, dado visível a quem não devia, falha ao abrir, comprovante aprovado indevidamente) é corrigido na hora, com nova versão.
- **Onde investigar:** Crashlytics para falhas do app (ADR 0021), logs das Edge Functions e do Postgres no painel do Supabase, advisors e a tabela `scheduled_notifications_log` para os lembretes e as cobranças.
- **Pedido de exclusão de conta por e-mail** (`telas.md`, 12.2): conferir que o pedido veio do e-mail da conta e chamar `delete_account` pela sessão simulada no SQL (`request.jwt.claims` com o `sub` da conta, como nos M11 a M13), sem escrever direto nas tabelas. Se a função recusar, responder com o bloqueio da RN103 que falta resolver. Responder em até 15 dias, sem guardar o pedido no repositório.
- **Vazamento de dado pessoal:** tirar o acesso primeiro (política de RLS ou função, por migração com o ensaio), avisar no grupo quem foi afetado e registrar o que aconteceu no `setup.md`, seção 9.

## 9. Google Play (a partir de janeiro de 2027)

Os textos da loja, o formulário de segurança de dados e as capturas ficam no `docs/play-store.md`, escrito na sessão L6. O fluxo de versão é o mesmo da seção 5, com o AAB do `release.yml` enviado ao Console no lugar do APK, e a trilha (teste fechado ou produção) no lugar do grupo do Firebase.
