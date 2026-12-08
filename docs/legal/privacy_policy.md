# Política de Privacidade do VoleiIn

Versão 1.0 · em vigor desde [A ESCREVER]

> Esqueleto da sessão L1 (08/12/2026). Cada seção traz, em notas como esta, os fatos que o texto precisa cobrir e de onde vêm. Escreva o texto abaixo de cada título, em pt-BR, tratando por você, e apague todas as notas e os marcadores antes de publicar (README.md desta pasta). As referências (RN, RF, documentos) são só para quem escreve.
> Pendências do responsável que entram aqui: conferir os termos de retenção e de uso de dados da Claude API (stacks.md, 13.3) e o prazo de guarda dos registros do Crashlytics.

## 1. Quem cuida dos seus dados

> Controlador: o responsável, pessoa física, autor do app como TCC. Nome: [A ESCREVER]. Contato para assuntos de privacidade: contato@voleiin.com.br.
> A Lei Geral de Proteção de Dados (Lei 13.709/2018) é a referência.

[A ESCREVER]

## 2. Quais dados o app trata e para quê

> Para cada item, a finalidade. A base legal, em geral, é a execução do serviço que a pessoa pediu ao criar a conta; os registros de falha, o legítimo interesse em manter o app funcionando.
> Conta: nome, apelido, e-mail, senha (guardada só como hash pelo serviço de login) ou a conta Google usada no login. Para entrar e identificar a pessoa.
> Telefone, opcional: oculto por padrão; se a pessoa o tornar visível, quem compartilha um grupo ou um jogo com ela o vê (RN101). Para o contato entre os jogadores.
> Chave Pix, opcional: para receber os pagamentos dos jogos de que a pessoa é recebedora.
> Foto de perfil e foto do grupo, opcionais.
> Grupos, jogos, listas de presença e de espera, faltas, multas, valores a pagar e pagamentos: para organizar os jogos e calcular o rateio.
> Comprovantes de pagamento (imagem ou PDF) e os dados lidos deles: valor, data e hora, nome e chave do destinatário, ID da transação (seção 4).
> Token do aparelho para notificações push e as preferências de notificação.
> Registro do aceite destes documentos: data, hora e versão (RF105).
> Registros de falha do app (Firebase Crashlytics): modelo do aparelho, versão do Android e do app e o ponto do erro, sem o conteúdo das telas.
> O app não usa localização do aparelho, contatos, publicidade nem análise de comportamento.

[A ESCREVER]

## 3. Quem vê o quê dentro do app

> Nome, apelido e foto: quem compartilha com a pessoa um grupo atual ou qualquer jogo, atual ou passado. Exceções: quem tem o link de convite de um jogo e entrou na conta vê, na prévia, o apelido ou nome e a foto de quem está na lista; o admin de um grupo vê quem pediu para entrar enquanto o pedido está pendente (RN107).
> Telefone: só se a pessoa o tornar visível, para quem compartilha grupo ou jogo com ela (RN101).
> Chave Pix do recebedor: todos os participantes da lista do jogo, inclusive quem entrou pelo link, desde a criação do jogo e mesmo depois de pagarem; e quem tem valor Pendente ou Em análise devido a ele. A prévia do convite não mostra a chave (RN102).
> Comprovante: só quem pagou e o recebedor daquele valor (stacks.md, 13.1).

[A ESCREVER]

## 4. Leitura dos comprovantes por inteligência artificial

> O comprovante enviado vai a um provedor de inteligência artificial (Claude API, da Anthropic, nos Estados Unidos) só para ler os dados do pagamento. O app confere esses dados com o valor e a chave do recebedor; se não batem, o recebedor confere à mão.
> Os dados lidos ficam guardados no histórico do pagamento sem prazo, mesmo depois de o arquivo ser apagado (stacks.md, 13.3; RN91).
> O que o provedor faz com o arquivo: [A ESCREVER depois de conferir os termos de retenção e de uso de dados da Claude API].

[A ESCREVER]

## 5. Serviços que tratam dados para o app

> Operadores, cada um só para a sua função:
> - Supabase: banco de dados, login, arquivos e funções do servidor, em São Paulo (Brasil).
> - Anthropic (Claude API): leitura dos comprovantes, nos Estados Unidos.
> - Google: login com Google, notificações push (Firebase Cloud Messaging), registros de falha (Firebase Crashlytics) e distribuição da versão de teste (Firebase App Distribution).
> - Resend: envio dos e-mails com o código de confirmação, nos Estados Unidos.
> - Cloudflare: páginas de convite e destes documentos, e o encaminhamento do contato@voleiin.com.br.
> Transferência internacional: Anthropic, Google, Resend e Cloudflare podem tratar dados fora do Brasil. [A ESCREVER a base da transferência.]
> Nenhum dado é vendido nem usado para publicidade.

[A ESCREVER]

## 6. Por quanto tempo os dados ficam guardados

> Conta e perfil: enquanto a conta existir.
> Arquivo do comprovante: apagado 30 dias depois da decisão (aprovação automática, aprovação ou recusa pelo recebedor, ou recusa por ID repetido). Comprovante Em análise não tem prazo até a decisão (RN91, RN92).
> Registro do comprovante (dados lidos, resultado das conferências, status, decisão e observação do recebedor, ID da transação): sem prazo, para o histórico e para impedir o uso repetido do mesmo comprovante (RN91).
> Histórico de jogos, presenças, multas e valores: sem prazo, anonimizado se a conta for excluída (seção 7).
> Registros de falha: [A ESCREVER, prazo do Crashlytics].

[A ESCREVER]

## 7. Exclusão da conta

> Pelo app (Perfil, Excluir conta) ou pelo caminho de voleiin.com.br/excluir-conta.
> Bloqueios: valor a pagar ou a receber Pendente ou Em análise; último admin de um grupo; único admin ou recebedor de um jogo Aberto ou Confirmado; num jogo ainda não concluído que pode gerar valor (RN103).
> Na exclusão: nome, apelido, foto, telefone, chave Pix e e-mail são anonimizados; as fotos são apagadas; tokens de push, preferências, identidades de login e sessões são apagados; a pessoa sai das listas de jogos não iniciados e dos grupos (RN104; stacks.md, 13.2).
> Fica, ligado a um perfil anônimo chamado Usuário removido: o histórico de jogos, presenças, multas, valores e comprovantes, inclusive o nome e a chave do recebedor lidos num comprovante (RN91).
> O e-mail fica livre para uma conta nova, sem ligação com a antiga.

[A ESCREVER]

## 8. Seus direitos

> Direitos do titular da LGPD (art. 18): confirmar e acessar os dados, corrigir, anonimizar ou excluir, saber com quem são compartilhados, revogar o consentimento.
> No app: ver e corrigir o perfil (RF12), tornar o telefone oculto, trocar a chave Pix, desligar categorias de notificação, excluir a conta (RF13).
> O resto, pelo contato@voleiin.com.br. Prazo de resposta: [A ESCREVER].

[A ESCREVER]

## 9. Segurança

> Conexões criptografadas; cada tabela do banco com regras de acesso que só liberam a quem as regras de visibilidade permitem; comprovantes em área privada, abertos por links temporários; segredos só no servidor.
> Sem cópia de segurança do banco (D12): [A ESCREVER se e como mencionar].

[A ESCREVER]

## 10. Menores de idade

> O app é só para maiores de 18 anos (D11) e não trata, de propósito, dados de menores.

[A ESCREVER]

## 11. Mudanças nesta Política

> Mudança de conteúdo gera uma versão nova, mostrada no app, que pede um novo aceite (RF105).

[A ESCREVER]

## 12. Contato

> contato@voleiin.com.br.

[A ESCREVER]
