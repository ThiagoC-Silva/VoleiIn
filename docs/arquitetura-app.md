# Guia de Arquitetura

> Decisões de 09/11/2026. Base: `stacks.md` (seções 3, 4 e 11), `contratos-api.md` (seções 1, 2 e 9), `modelo-dados.md` e `requisitos-nao-funcionais.md`.
> Padrões concretos para copiar. Se um caso não couber aqui, pare e pergunte antes de inventar um padrão novo. Um padrão novo entra neste documento antes de se repetir no código.

## 1. Princípio

**O app exibe; o servidor decide.** Rateio, multa, status, prazo e permissão são calculados no banco (CLAUDE.md, "Nunca faça"). O app:

- **lê** tabelas por `select`, limitado pelo RLS, e assina o Realtime;
- **muda estado** só por `supabase.rpc` (funções SQL) e `supabase.functions.invoke` (Edge Functions). As únicas escritas diretas são as da seção 9 do `contratos-api.md`;
- **mostra** o resultado e converte códigos de erro em texto.

Se uma tela parecer precisar de um `insert` ou `update` direto numa tabela de regra, falta uma função no servidor. Pare e pergunte.

## 2. Estrutura do app

```
app/lib/
  main.dart                 # lê o ambiente, inicia Supabase, roda o app
  app.dart                  # MaterialApp.router, tema, localização
  core/
    env.dart                # variáveis de --dart-define (setup.md, seção 5.1)
    supabase.dart           # provider do SupabaseClient
    router/                 # go_router: rotas, redirects, nomes de rota
    theme/app_theme.dart    # docs/ui/design-system.md, seção 9
    errors/                 # AppException, ErrorCode, conversão e texto
    format/                 # dinheiro, data e hora (seção 8)
    realtime.dart           # ajudante de assinatura (seção 6)
    submit_controller.dart  # base dos controllers de formulário (seção 5)
    photo_picker.dart       # foto da galeria ou da câmera (perfil e grupo)
    share.dart              # compartilhamento do Android (share_plus)
    link_opener.dart        # abrir link fora do app (url_launcher, fatia 4)
    clock.dart              # relógio do aparelho, só para mostrar (seção 8)
    date_time_picker.dart   # seletores nativos de data e hora
  l10n/app_pt.arb           # todos os textos da interface
  shared/widgets/           # componentes do design system
  features/
    auth/                   # RF01 a RF13, RF101, RF105 a RF108
    groups/                 # RF14 a RF25, RF102, RF103
    games/                  # RF26 a RF45
    attendance/             # RF46 a RF55
    penalties/              # RF56 a RF65
    splits/                 # RF66 a RF76
    payments/               # RF77 a RF87
    notifications/          # RF88 a RF100, RF104
      data/                 # repositórios: única camada que fala com o Supabase
      domain/               # modelos freezed e enums, sem regra de negócio
      presentation/         # telas, widgets da feature e providers
app/test/                   # espelha lib/
app/integration_test/       # fluxos de ponta a ponta no emulador
```

**Fluxo de dependência:** `presentation` → `data` → `domain`. `domain` não importa nada de Flutter nem do Supabase. Uma feature pode ler o `domain` de outra, mas não o `data` nem o `presentation`. O que é comum sobe para `core/` ou `shared/`. A exceção é a sessão: qualquer feature lê o usuário logado pelo `sessionUserIdProvider` de `features/auth/presentation/auth_providers.dart` (fatia 3, para marcar "você" nas listas).

**Trecho de uma feature dentro da tela de outra** (decisão de 16/11/2026, fatia 4): quem monta é o roteador (`core/router/`), que já conhece as telas de todas as features. A tela que recebe o trecho declara um parâmetro (o widget ou um construtor dele) e não importa nada da outra feature. Exemplo: o detalhe do grupo recebe do roteador a seção "Próximos jogos", com os cards e a leitura dos jogos, que são da feature `games` (`docs/ui/telas.md`, 7.6). O mesmo vale para uma tela de uma feature aberta na aba de outra: o perfil de outra pessoa (`auth`) ganha uma segunda rota no ramo da aba Jogos.

**Sem camada de casos de uso.** A regra está no servidor, então o repositório chama a função e o provider expõe o resultado. Uma camada a mais só repassaria chamadas.

## 3. Pacotes

| Pacote | Uso |
|--------|-----|
| `supabase_flutter` | Banco, Auth, Storage, Edge Functions e Realtime |
| `flutter_riverpod` (3.x) | Estado e injeção de dependência |
| `go_router` | Rotas e deep links |
| `freezed`, `freezed_annotation`, `json_serializable`, `json_annotation`, `build_runner` | Modelos imutáveis e JSON |
| `flutter_localizations`, `intl` | Textos (`flutter gen-l10n`) e formatação de datas |
| `timezone` | Conversão para `America/Fortaleza` (RN01) |
| `material_symbols_icons` | Ícones (`design-system.md`, seção 6) |
| `google_sign_in` | Login com Google |
| `image_picker` | Foto do perfil, da galeria ou da câmera, já reduzida a 1024 px no maior lado (fatia 2), e a imagem do comprovante, até 2.576 px (fatia 6) |
| `share_plus` | Compartilhar o código do grupo (fatia 3), o link do jogo (fatia 8) e a lista em texto (fatia 7) |
| `url_launcher` | Abrir o link do Google Maps do jogo, o discador e o WhatsApp no perfil de outra pessoa (fatia 4, decisão de 16/11/2026), e o PDF do comprovante (fatia 6). Mantido pelo time do Flutter, sem custo |
| `file_picker` | Escolher o PDF do comprovante (fatia 6). A imagem vem do `image_picker`, reduzida a 2.576 px no maior lado |
| `firebase_core`, `firebase_messaging` | Token do FCM e o push tocado (fatia 7). O app usa o token de registro (`getToken`), o alvo da `send-push`, e não o FID do `register()` do `firebase_messaging` 17. Sem o Firebase iniciado (testes de integração), a camada `core/push/` não faz nada |
| `flutter_local_notifications` | Mostra o push que chega com o app aberto e cria o canal `voleiin` (fatia 7). Pede o desugaring e o `compileSdk` 37 no Gradle |
| `app_links` | Entra na fatia 8 (`stacks.md`, 3.1) |
| `firebase_crashlytics` | Falhas do build de release, sem dado pessoal (lançamento, ADR 0021). Com o plugin `com.google.firebase.crashlytics` no Gradle, que envia o mapeamento do R8 |
| `flutter_launcher_icons` (dev) | Gera o ícone adaptativo (frente, fundo e monocromático) a partir dos PNGs do responsável (lançamento, `docs/ui/referencias/lancamento/identidade-visual.md`). Só roda à mão, quando o ícone muda |
| `http` | Já vem com `supabase_flutter`; declarada porque a conversão de erros cita `ClientException` (seção 7) |
| `mocktail` (dev) | Dublês nos testes |
| `flutter_lints` (dev) | Regras do `dart analyze` |

**Pacote novo** precisa de motivo, de custo zero e de entrada nesta tabela antes de ir para o `pubspec.yaml`. Fora da lista: `flutter_markdown` e seus *forks* (os textos legais usam um leitor próprio do Markdown simples de `docs/legal/README.md`, D14), `riverpod_generator` (ver seção 5), `google_fonts` (fontes vão como asset), `shared_preferences` (o app não guarda dados no aparelho, RNF07), `connectivity_plus` (a falta de conexão é detectada pelo erro da chamada, seção 7).

## 4. Modelos (`domain`)

- Um modelo por linha de tabela ou retorno de função, com `freezed` e `json_serializable`.
- Nomes de campo em `camelCase` no Dart. O JSON segue o `snake_case` do banco por configuração global, em `app/build.yaml`:
  ```yaml
  targets:
    $default:
      builders:
        json_serializable:
          options:
            field_rename: snake
  ```
- Enums do banco viram enums Dart com o valor do banco em `@JsonValue('under_review')`. Valor desconhecido quebra a leitura de propósito (`unknownEnumValue` não é usado), porque um enum novo exige atualização do app.
- **Dinheiro:** `int` com sufixo `Cents` (`amountCents`). Nunca `double`, nem em conta intermediária.
- **Instantes:** `DateTime` em UTC, como vêm do banco. A conversão para `America/Fortaleza` acontece só na exibição (seção 8).
- O modelo não calcula regra. `estimatedShareCents` (RN24), por exemplo, é exibição e mora em `core/format`, não no modelo.

## 5. Riverpod

Riverpod 3, com providers escritos à mão, sem `riverpod_generator`. A geração de código fica restrita a `freezed` e `json_serializable`, e o agente lê o provider tal como ele roda.

| Necessidade | Provider | Exemplo |
|-------------|----------|---------|
| Cliente ou repositório | `Provider` | `profileRepositoryProvider` |
| Dados de uma tela | `FutureProvider.autoDispose` ou `.family` | `gameDetailProvider(gameId)` |
| Dados com Realtime | `AsyncNotifierProvider.autoDispose.family`, que assina no `build` (seção 6) | `attendanceProvider(gameId)` |
| Ação do usuário (formulário, botão) | `AsyncNotifierProvider.autoDispose`, com o estado da submissão | `profileEditControllerProvider` |
| Sessão | `StreamProvider` sobre `onAuthStateChange` | `authStateProvider` |

Regras:
- Depois de uma mutação, o controller chama `ref.invalidate` nos providers de leitura afetados. O app não monta a resposta à mão: ela vem do servidor na próxima leitura.
- Tela de dados usa `.autoDispose`: ao sair da tela, a assinatura e o dado somem (RNF07, nada guardado para consulta offline).
- Widgets leem com `ref.watch` e chamam ações com `ref.read(...notifier)`. Nunca `ref.read` no `build`.
- Nos testes, repositórios são trocados com `ProviderScope(overrides: [...])`.
- **Sem repetição automática:** o Riverpod 3 repete sozinho uma leitura que falhou. O `ProviderScope` do `main` e o dos testes desligam isso (`retry: (_, _) => null`): quem tenta de novo é a pessoa, pelo botão "Tentar de novo" (research R4 de `specs/001-conta-e-perfil`).
- **Formulários:** o controller estende `SubmitController` (`core/submit_controller.dart`; até a fatia 2, em `features/auth/presentation/`). O estado é o da submissão, e cada ação devolve `AppException?`, nulo no sucesso, para a tela decidir se o erro vai para o campo ou para o `SnackBar`. O `build` dele é síncrono, para o controller nascer em `AsyncData`: com um `build` assíncrono, a tela começa "ocupada", desabilita os campos no primeiro quadro e perde o `autofocus`.

## 6. Realtime

**O Realtime é só um sinal para recarregar.** Ao receber qualquer mudança, o provider recarrega a leitura completa. O app nunca aplica o evento sobre o estado local: assim a tela mostra sempre o que o servidor e o RLS devolvem, e não há fusão de estado para errar.

```dart
class AttendanceNotifier extends AsyncNotifier<Attendance> {
  AttendanceNotifier(this.gameId);
  final String gameId;

  @override
  Future<Attendance> build() async {
    final channel = ref.read(supabaseProvider)
        .channel('attendance:$gameId')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'game_participants',
          filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'game_id', value: gameId),
          callback: (_) => ref.invalidateSelf(),
        )
        .subscribe();
    ref.onDispose(channel.unsubscribe);
    return ref.read(attendanceRepositoryProvider).fetch(gameId);
  }
}

final attendanceProvider = AsyncNotifierProvider.autoDispose
    .family<AttendanceNotifier, Attendance, String>(AttendanceNotifier.new);
```

**Assinatura pronta também é sinal** (fatia 7): o que muda entre a primeira leitura e a confirmação da assinatura não chega pelo Realtime. Quem precisa do valor certo, como o ponto do sino, relê quando a assinatura fica pronta (`RealtimeSubscribeStatus.subscribed`). O provider que se refaz a cada evento (`invalidateSelf`) não pode fazer isso, porque cada refação assina de novo; o do sino relê o valor sem refazer a assinatura.

As tabelas que entram na publicação `supabase_realtime` são as do `stacks.md` (seção 4.1): `games`, `game_participants`, `game_waitlist` e `notifications`. A inclusão é feita por migração, na fatia que usa cada uma.

## 7. Erros

Tudo o que sai do Supabase passa por uma conversão única, em `core/errors/`, e vira `AppException(ErrorCode code)`.

| Origem | Como chega | Vira |
|--------|------------|------|
| Função SQL | `PostgrestException` com `code == 'P0001'` e o código em `message` | `ErrorCode` correspondente |
| Edge Function | `FunctionException` com `{ "error": { "code": ... } }` no corpo | `ErrorCode` correspondente |
| Trigger de escrita direta | `PostgrestException` `P0001` (por exemplo, `PIX_KEY_IN_USE`) | `ErrorCode` correspondente |
| Supabase Auth | `AuthException` | Código do app pelas tabelas do `docs/copy.md` (seções 5.5 e 6.8) |
| Storage | `StorageException` | `photoTooLarge` (HTTP 413) ou `photoInvalidType` (`invalid_mime_type`), pelo `docs/copy.md` (seção 6.8) |
| Login com Google | Retorno nulo do `google_sign_in` (seletor fechado) ou exceção dele | Nulo não é erro. A exceção vira `authGoogleFailed` |
| Sem rede | `SocketException`, `ClientException`, `TimeoutException` | `ErrorCode.noConnection` (RNF07) |
| Qualquer outra coisa, ou código desconhecido | — | `ErrorCode.internalError` |

- `ErrorCode` é um enum com os códigos do `contratos-api.md` (seção 2) que o app já usa, mais `noConnection` e os de autenticação. Ele cresce a cada fatia, junto com os textos do `docs/copy.md`. Ao fim da fatia 8, tem todos os códigos do catálogo.
- O texto vem de uma função com `switch` exaustivo sobre `ErrorCode`, que lê o `app_pt.arb` (`errorGameFull`, `errorNotFound` etc.). Código novo sem texto não compila.
- A tela não lê `message` do Postgres nem mostra texto técnico.
- Erro ao carregar a tela vira o estado de erro ou de sem conexão (`design-system.md`, 7.16). Erro de uma ação vira `SnackBar`, e a tela continua como estava.
- **Erro do servidor num campo** (e-mail em uso, senha atual errada) vai pelo `forceErrorText` do campo. Ele só sai do campo no quadro seguinte ao `setState`, então a tela limpa o erro e espera `afterServerErrorCleared()` (`shared/widgets/form_fields.dart`) antes de chamar o `validate()`. Sem isso, o novo envio é barrado pelo erro antigo.
- **Campos fora da tela também são validados:** o `FormScrollView` monta todos os campos de uma vez. Uma lista sob demanda (`ListView`, `SliverList`) tira da árvore o campo que saiu da tela, e o `Form.validate()` deixa de conferi-lo.

## 8. Dinheiro, data e hora

- **Dinheiro:** `formatCents(int cents)` devolve `R$ 1.234,56`, com conta inteira (`cents ~/ 100` e `cents % 100`), sem `double` (RN04, RNF06). Na entrada, o campo de dinheiro converte o texto digitado direto para centavos inteiros.
- **Data e hora:** `formatDate` (`dd/mm/aaaa`), `formatTime` (`HH:mm`, 24 horas) e `formatShortDate` (`qui, 22/10`, formato no `docs/copy.md`) convertem de UTC para `America/Fortaleza` com o pacote `timezone`, iniciado no `main`. A hora do aparelho e o fuso dele não entram na conta.
- **Envio de instantes:** o app converte o que a pessoa escolheu (em `America/Fortaleza`) para UTC e envia em ISO 8601 (`contratos-api.md`, seção 1).
- **Relógio do aparelho:** pode **esconder** um botão que já não faz sentido (por exemplo, "Entrar na lista" depois do início) ou mostrar um texto relativo ("começa em 2 h"). Nunca **libera** uma ação nem decide um resultado: quem decide é o servidor, e a recusa dele (`GAME_STARTED` etc.) é tratada como erro de ação (RN02).

## 9. Navegação

- `go_router`, com as rotas em `core/router/`. Cada rota tem um nome constante. Navegação sempre por nome (`context.goNamed`), nunca por caminho escrito no widget.
- As raízes da navegação inferior usam `StatefulShellRoute.indexedStack`. Os destinos estão em `docs/ui/telas.md`.
- **Redirecionamentos**, nesta ordem: sem sessão → login, salvo nas rotas de acesso (`/signup`, `/confirm-email`, `/forgot-password`); com sessão numa rota de acesso → `/games`; termos não aceitos na versão vigente (RF105) → `/terms`; caso contrário, segue. E-mail não confirmado não tem sessão, porque a confirmação é por código (ADR 0017): a `/confirm-email` é aberta pelo cadastro e pelo erro `email_not_confirmed` do login, e não por redirecionamento (`docs/ui/telas.md`, seção 3.1).
- **Estado de acesso em memória:** o e-mail do código pendente (cadastro, recuperação e troca de e-mail) e o resultado da conferência dos termos ficam em providers, nunca no aparelho nem na rota. A conferência roda ao abrir o app com sessão e depois de cada login, e é refeita depois do aceite.
- **Deep links** (fatia 8): `/g/:code` e `/j/:code`, lidos pelo `app_links` (o *deep linking* próprio do Flutter fica desligado). Sem sessão, o convite fica num provider em memória (não no aparelho, RNF07; decisão mantida em 02/12/2026) e é retomado depois do login e dos termos. O detalhe está em `docs/ui/telas.md`, 11.1.
- Parâmetro de rota é sempre um ID ou um código. Os dados são relidos do servidor ao abrir a tela, nunca passados como objeto entre telas.

## 10. Textos

- Toda string de interface fica em `app/lib/l10n/app_pt.arb`, gerada com `flutter gen-l10n` (`generate: true` no `pubspec.yaml` e `l10n.yaml` com `pt` como único idioma).
- A chave é em inglês e `camelCase`, prefixada pela feature: `gamesEmptyTitle`, `paymentsCopyPixKey`. Erros usam `error` + o código em `camelCase`.
- Textos com valor usam placeholders do ARB (`{amount}`), preenchidos com o texto já formatado pela seção 8.
- O texto vem do catálogo de textos, `docs/copy.md`, que cresce a cada fatia.

## 11. Testes

| Tipo | Onde | O que cobre | Regras |
|------|------|-------------|--------|
| Unitário | `app/test/**` | Formatação, conversão de erros, modelos (JSON de ida e volta), controllers com repositório falso | Sem rede, sem Supabase |
| Widget | `app/test/**` | Cada tela nos estados carregando, vazio, erro, sem conexão e com dados; textos vindos do ARB; fonte em 150% sem `overflow` | Repositórios trocados por `mocktail` via `ProviderScope.overrides` |
| Integração | `app/integration_test/` | Os fluxos de "Pronto quando" de cada fatia | No emulador, contra o Supabase local com o seed |

- O arquivo de teste espelha o caminho do arquivo testado: `lib/core/format/money.dart` → `test/core/format/money_test.dart`.
- **Testes de tela montam o app inteiro** pelo `TestHarness` (`test/helpers/harness.dart`): o roteador real, os repositórios trocados por dublês e um celular de 360 × 760 dp. Cada teste diz só o que muda (`h.signedIn()`, `h.ownProfile(...)`, `h.termsAccepted(...)`).
- **Integração** lê os códigos dos e-mails pela API do Mailpit (`integration_test/mailpit.dart`).
- O resultado esperado vem dos documentos (`testes-referencia.md`, RN, RF), nunca do que o código devolve.

## 12. Exemplo: perfil (fatia 2)

A feature real de perfil, em `app/lib/features/auth/`, mostra o padrão completo: leitura direta, escrita direta permitida, erro de *trigger* e foto no Storage. Os trechos abaixo são resumidos; o código é a referência.

**`domain/`:** um modelo `freezed` por linha lida (`Profile`, `ProfilePrivate`) e um que junta as duas para a tela (`OwnProfile`). O tipo da chave Pix é um enum com o valor do banco (`PixKeyType`), e a conferência, a normalização e a exibição por tipo ficam em `pix_key.dart`, repetindo a regra do banco só para o aviso no campo.

**`data/profile_repository.dart`**
```dart
class ProfileRepository {
  ProfileRepository(this._db);
  final SupabaseClient _db;

  String get _uid => _db.auth.currentUser!.id;

  Future<OwnProfile> fetchOwn() => guard(() async {
    final results = await Future.wait([
      _db.from('profiles')
          .select('id, name, nickname, display_name, photo_path')
          .eq('id', _uid).single(),
      _db.from('profile_private')
          .select('phone, phone_visible, pix_key_type, pix_key')
          .eq('user_id', _uid).single(),
    ]);
    return OwnProfile(
      profile: Profile.fromJson(results[0]),
      private: ProfilePrivate.fromJson(results[1]),
    );
  });

  // Escrita direta permitida: contratos-api.md, seção 9. Os dois nulos
  // removem a chave, e a trigger da RN105 recusa com PIX_KEY_IN_USE.
  Future<void> updatePixKey({required PixKeyType? type, required String? key}) =>
      guard(() async {
        await _db.from('profile_private')
            .update({'pix_key_type': type?.value, 'pix_key': key})
            .eq('user_id', _uid);
      });
}
```

`guard` (em `core/errors/`) executa a chamada e converte qualquer exceção em `AppException` pela tabela da seção 7. Um repositório que chama função SQL segue o mesmo formato, com `_db.rpc('create_group', params: {'p_name': name})`.

**`presentation/profile_providers.dart` e o controller**
```dart
final ownProfileProvider = FutureProvider.autoDispose<OwnProfile>(
  (ref) => ref.watch(profileRepositoryProvider).fetchOwn(),
);

class ProfilePixController extends SubmitController {
  Future<AppException?> remove() async {
    final error = await submit(
      () => ref.read(profileRepositoryProvider).updatePixKey(type: null, key: null),
    );
    // Depois da mutação, o perfil relê do servidor.
    if (error == null && ref.mounted) ref.invalidate(ownProfileProvider);
    return error;
  }
}
```

**`presentation/profile_pix_screen.dart`**
```dart
final profile = ref.watch(ownProfileProvider);
return Scaffold(
  appBar: InnerAppBar(title: l10n.profilePix),
  body: switch (profile) {
    AsyncValue(:final value?) => _PixForm(private: value.private),
    AsyncError(:final error) => ErrorStateView(
      error: error,
      onRetry: () => ref.invalidate(ownProfileProvider),
    ),
    _ => const LoadingState(),
  },
);
```

Na remoção, a tela abre a confirmação destrutiva, chama `remove()` e, se voltar `PIX_KEY_IN_USE`, mostra o `SnackBar` com o texto do código, e a chave continua (`docs/ui/telas.md`, 5.9).

**`test/features/auth/presentation/profile_pix_screen_test.dart`**
```dart
setUp(() {
  h = TestHarness();
  h.signedIn();
  h.ownProfile(pixKeyType: PixKeyType.cpf, pixKey: '52998224725');
});

testWidgets('S13: CPF com dígito errado mostra erro e não chama o servidor', (tester) async {
  await h.pumpApp(tester, location: '/profile');
  await h.push(tester, '/profile/pix');

  await tester.enterText(find.byType(TextFormField), '52998224724');
  await tester.tap(buttonWithText<FilledButton>(l10nPt.commonSave));
  await tester.pumpAndSettle();

  expect(find.text(l10nPt.pixInvalidCpf), findsOneWidget);
  verifyNever(() => h.profiles.updatePixKey(type: any(named: 'type'), key: any(named: 'key')));
});
```

## 13. Anti-padrões

| Não faça | Por quê |
|----------|---------|
| Calcular rateio, multa, status ou "pode/não pode" no app | O servidor decide; duas implementações divergem, e um centavo errado quebra a validação do comprovante (RN04, RN88) |
| `double` para dinheiro, inclusive em conta intermediária | Erro de arredondamento |
| `DateTime.now()` para liberar uma ação | Relógio do aparelho não é confiável (RN02) |
| `insert`/`update` em tabela de regra | Só as funções validam papel, tempo e estado (`contratos-api.md`, seção 9) |
| Aplicar o evento do Realtime sobre o estado local | Diverge do servidor e do RLS; recarregue (seção 6) |
| Passar um objeto inteiro entre telas | Fica velho; passe o ID e releia |
| String de interface no código | Tudo vem do ARB (seção 10) |
| Cor ou hex no widget | Tudo vem do tema (`design-system.md`, seção 9) |
| Mostrar `e.toString()` ou a mensagem do Postgres | Texto técnico para o usuário; use o `ErrorCode` |
| Guardar dados no aparelho (cache, `shared_preferences`, banco local) | Sem uso offline (RNF07) |
| Altura fixa em componente com texto | Quebra com a fonte em 150% (RNF05) |
| `Icons.*` do Material | Os ícones são os do `material_symbols_icons` |

## 14. Convenções do servidor

### 14.1 Migrações

- Sempre criadas com `supabase migration new <nome>`. O nome é em inglês e `snake_case` e diz o que muda (`create_enums`, `games_rls`, `create_join_game`).
- **Nunca edite uma migração que já foi aplicada na produção.** Corrija com uma migração nova. A produção não roda de novo um arquivo que já rodou, e editar faz o local e a produção divergirem em silêncio.
- Toda migração passa por `supabase db reset`, que recria o banco do zero e aplica todas em ordem.

### 14.2 Esquemas e permissões

- Tabelas, enums e funções chamadas pelo app ficam em `public`.
- **Funções auxiliares e internas ficam no esquema `private`**, que a API não expõe: `private.is_group_member`, `private.is_group_admin`, `private.is_game_admin`, `private.can_view_game`, `private.shares_context`, `private.emit_notification` e as tarefas agendadas. Em `public`, toda função vira uma chamada da API: um `shares_context(a, b)` público deixaria qualquer usuário descobrir quem se conhece.
- **Privilégios padrão revogados** na primeira migração: tabela ou função nova nasce sem acesso para `anon` e `authenticated`. Cada fatia concede o que precisa:
  - `grant select` nas tabelas que o app lê;
  - `grant insert`/`update` **por coluna** nas escritas diretas da seção 9 do `contratos-api.md`;
  - `grant execute ... to authenticated` em cada função pública do app.
- RLS ativado em toda tabela, e o teste da fatia 1 falha se alguma ficar sem (CLAUDE.md, "Nunca faça").
- As Edge Functions chamam funções de `public` com `execute` só para `service_role`, e estas chamam as de `private` (ADR 0019, 24/11/2026).

### 14.3 Formato de uma função do app

```sql
create or replace function public.leave_game(p_game_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  v_game public.games;
begin
  -- Ordem das validações: contratos-api.md, seção 1.
  if v_uid is null then
    raise exception using errcode = 'P0001', message = 'NOT_AUTHENTICATED';
  end if;

  select * into v_game from public.games where id = p_game_id for update;
  if not found or not private.can_view_game(p_game_id, v_uid) then
    raise exception using errcode = 'P0001', message = 'NOT_FOUND';
  end if;

  -- papel, estado, tempo (now() do servidor), dados de entrada...

  return jsonb_build_object('status', 'cancelled');
end;
$$;

revoke execute on function public.leave_game(uuid) from public, anon;
grant execute on function public.leave_game(uuid) to authenticated;
```

- Nomes qualificados (`public.games`, `private.can_view_game`), porque o `search_path` é vazio.
- Violação de índice único em corrida é capturada (`exception when unique_violation`) e convertida no código de negócio (`contratos-api.md`, seção 1).

### 14.4 Testes do servidor

| Tipo | Onde | Comando |
|------|------|---------|
| pgTAP (schema, RLS, funções) | `supabase/tests/database/<assunto>.test.sql` | `supabase test db` |
| Edge Functions | `supabase/functions/<nome>/*_test.ts` | `deno test` |
| Concorrência | `supabase/functions/_tests/concurrency/*_test.ts`, com conexões separadas ao banco local | `deno test --allow-net --allow-env --allow-read` |

- Cada teste pgTAP roda numa transação desfeita no fim, sem deixar dados.
- Um teste pgTAP não depende do seed: os personagens que ele usa (Ana, Bruno, Carla e Diego, com os IDs fixos de `setup.md`, seção 8) são inseridos no começo da transação, com `on conflict do nothing`. Assim o teste roda no banco com seed e no banco do ensaio de migração, montado com a cópia da produção (`setup.md`, 9.2).
- O teste de RLS simula o usuário como a API faz: `set local role authenticated` e `set local request.jwt.claims` com o `sub` do usuário.
- Os IDs dos cenários de `testes-referencia.md` (T01, I04...) aparecem no nome de cada asserção, para ligar a falha à regra.

### 14.5 Edge Functions

- Uma pasta por função em `supabase/functions/<nome>/index.ts`, com código comum em `supabase/functions/_shared/`.
- Verificação do JWT de quem chama em toda função de app. Funções internas exigem a chave de serviço (`stacks.md`, 13.4).
- Respostas de erro no formato do `contratos-api.md` (seção 1).
- Logs estruturados em JSON (`event`, IDs, `result`), sem dados pessoais (`stacks.md`, seção 9).
- Serviços externos (Claude API, FCM) passam por uma interface em `_shared/`, trocada por um dublê nos testes.
