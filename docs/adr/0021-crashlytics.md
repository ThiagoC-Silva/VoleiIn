# 0021. Firebase Crashlytics para as falhas do app

- **Status:** Aceito
- **Data:** 2026-12-08

## Contexto
O ADR 0009 adiou a ferramenta de observabilidade até "os primeiros usuários reais na produção". Esse gatilho chega com o teste fechado pelo Firebase App Distribution (`plano-lancamento.md`, marco L-C): até 20 aparelhos de outras pessoas, com versões que não atualizam sozinhas. Sem ferramenta, uma falha no aparelho de um testador só chega ao responsável se ele avisar, e sem o ponto do erro. O teto de custo continua em US$ 5 por mês (RNF10), e o app já usa o projeto Firebase `voleiin` para o push (ADR 0020).

## Decisão
O app manda as falhas ao **Firebase Crashlytics**, no projeto `voleiin` (decisão D5 do responsável, 03/12/2026). As Edge Functions continuam nos logs do painel do Supabase, com o JSON estruturado de `stacks.md`, seção 9.

- Só o build de release envia. O build de debug e os testes não enviam.
- Os registros não levam dado pessoal: sem nome, e-mail, telefone ou chave Pix nas mensagens, chaves ou logs personalizados. O identificador de usuário do Crashlytics não é usado.
- A Política de Privacidade cita os registros de falha (`docs/legal/privacy_policy.md`, seção 2) e o formulário de segurança de dados da Play os declara (`plano-lancamento.md`, 5.4).

## Alternativas descartadas
- **Sentry:** cobre o app e as Edge Functions, mas é um serviço e uma conta novos, com limite mensal de eventos no plano grátis. O Crashlytics é grátis, sem limite prático para o tamanho do teste, e usa o projeto Firebase que já existe.
- **Continuar sem ferramenta:** com testadores que não são o responsável, a falha que ninguém relata não seria vista.

## Consequências
- Pacote novo `firebase_crashlytics` e o plugin do Gradle do Crashlytics (`arquitetura-app.md`, seção 3).
- As Edge Functions continuam sem alerta: um erro nelas aparece nos logs do Supabase, conferidos no acompanhamento semanal do teste fechado (`plano-lancamento.md`, seção 8).
- Os símbolos do código removido pelo R8 precisam chegar ao Crashlytics (o plugin do Gradle envia o arquivo de mapeamento no build de release), ou a pilha do erro fica ilegível.
- Substitui o ADR 0009.
