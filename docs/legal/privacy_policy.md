# Política de Privacidade do VoleiIn

Versão 1.0 · em vigor desde [A ESCREVER: data da primeira versão distribuída]

Esta Política explica quais dados pessoais o VoleiIn trata, para quê, com quem eles são compartilhados, por quanto tempo ficam guardados e como você exerce seus direitos, conforme a Lei Geral de Proteção de Dados Pessoais (Lei nº 13.709/2018, LGPD).

## 1. Quem cuida dos seus dados

O controlador dos dados é Thiago Carvalho da Silva, pessoa física, autor do VoleiIn, desenvolvido como trabalho de conclusão do Curso Superior de Tecnologia em Análise e Desenvolvimento de Sistemas do Instituto Federal de Educação, Ciência e Tecnologia do Piauí (IFPI), Campus Parnaíba. O IFPI não opera o app e não trata os dados dos usuários.

O canal para qualquer assunto de privacidade é o e-mail contato@voleiin.com.br. Como agente de tratamento de pequeno porte, o VoleiIn não indica um encarregado, e este canal cumpre o papel de atender você (Resolução CD/ANPD nº 2/2022, art. 11).

## 2. Quais dados o app trata e para quê

### Conta

- Nome, apelido, e-mail e senha. A senha é guardada pelo serviço de login só em forma cifrada, que não permite lê-la. Se você entra com o Google, recebemos o nome, o e-mail e um identificador da sua conta Google.
- Endereço IP e informações do aparelho de cada sessão de login, enquanto a sessão existir.
- Para quê: criar a conta, confirmar o e-mail, deixar você entrar e manter a conta segura.

### Perfil

- Foto de perfil, telefone e chave Pix, todos opcionais.
- O telefone fica oculto até você decidir mostrá-lo.
- Para quê: identificar você para o grupo, permitir o contato entre os jogadores e receber os pagamentos dos jogos em que você é quem recebe.

### Grupos e jogos

- Os grupos de que você participa, as solicitações de entrada, os jogos, as listas de presença e de espera, as faltas, as multas, as isenções, os valores a pagar e os pagamentos.
- Para quê: organizar os jogos, calcular o rateio e as multas e acompanhar quem já pagou.

### Comprovantes

- O arquivo do comprovante de pagamento (imagem ou PDF) e os dados lidos dele: valor, data e hora, nome e chave Pix de quem recebeu e o identificador da transação. Também o resultado das conferências, o status e a decisão e a observação de quem recebe.
- Para quê: confirmar o pagamento e impedir que o mesmo comprovante seja usado duas vezes.

### Notificações

- O identificador do seu aparelho para as notificações (token), suas preferências por categoria e o histórico das notificações que você recebeu.
- Para quê: avisar sobre jogos, valores, comprovantes e lembretes.

### Aceite dos documentos

- A data, a hora e a versão em que você aceitou estes documentos.
- Para quê: comprovar o aceite e pedir um novo quando a versão mudar.

### Registros de falha

- Quando o app trava, um registro técnico da falha: o ponto do erro, o modelo do aparelho, a versão do Android e do app, a memória e o espaço livre e um identificador da instalação. O registro não traz o conteúdo das telas nem seus dados de perfil.
- Para quê: encontrar e corrigir erros do app.

O VoleiIn não usa sua localização, seus contatos ou publicidade, e não faz análise de comportamento.

### Bases legais

- Execução do serviço que você pediu ao criar a conta (LGPD, art. 7º, V): conta, perfil, grupos, jogos, valores, comprovantes, notificações e aceite.
- Legítimo interesse em manter o app seguro e funcionando (LGPD, art. 7º, IX): sessões de login e registros de falha.

## 3. Quem vê o quê dentro do app

- Nome, apelido e foto: quem participa com você de um grupo atual ou de qualquer jogo, atual ou passado, na lista de presença ou de espera. Também quem tem o link de convite de um jogo em que você está, na prévia do convite, e os admins de um grupo em que você pediu para entrar, enquanto o pedido estiver pendente.
- Telefone: só se você decidir mostrá-lo, e só para quem participa com você de um grupo ou de um jogo.
- Chave Pix: só a de quem recebe por um jogo, e só para os participantes daquele jogo, inclusive quem entrou pelo link, desde a criação do jogo e mesmo depois de pagarem. Também a vê quem tem um valor pendente ou em análise devido a essa pessoa. A prévia do convite não mostra a chave.
- Comprovante: só quem pagou e quem recebe aquele valor.

## 4. Leitura dos comprovantes por inteligência artificial

O comprovante que você envia é mandado a um provedor de inteligência artificial, a Claude API, da Anthropic, só para ler os dados do pagamento. O app confere esses dados com o valor e com a chave Pix de quem recebe; se algo não confere, quem recebe confere à mão.

Pelos termos da Anthropic para o uso da API, o comprovante e a resposta não são usados para treinar modelos e são apagados pela Anthropic em até 30 dias, salvo quando a lei exige guardá-los ou quando o conteúdo é sinalizado por violar a política de uso dela.

Os dados lidos ficam guardados no histórico do pagamento, como descreve a seção 6.

## 5. Serviços que tratam dados para o VoleiIn

Cada serviço abaixo trata dados só para a sua função, seguindo as instruções e os termos de cada um:

- Supabase: banco de dados, login, arquivos e funções do servidor, com o banco em São Paulo.
- Anthropic: leitura dos comprovantes (seção 4).
- Google: login com Google, notificações (Firebase Cloud Messaging), registros de falha (Firebase Crashlytics) e distribuição da versão de teste (Firebase App Distribution, que guarda o nome e o e-mail de quem é convidado para testar).
- Resend: envio dos e-mails com o código de confirmação. Guarda o e-mail enviado e o endereço de destino.
- Cloudflare: páginas do convite e destes documentos e o encaminhamento das mensagens enviadas ao contato@voleiin.com.br.

Anthropic, Google, Resend e Cloudflare podem tratar dados fora do Brasil, em especial nos Estados Unidos. Essas transferências seguem as garantias contratuais de cada serviço, como cláusulas contratuais padrão, nos termos do art. 33 da LGPD.

Nenhum dado é vendido nem usado para publicidade.

## 6. Por quanto tempo os dados ficam guardados

- Conta e perfil: enquanto a conta existir. Na exclusão, os dados pessoais são apagados ou anonimizados (seção 7).
- Sessões de login: enquanto a sessão existir. Ao sair da conta ou excluí-la, a sessão é apagada.
- Arquivo do comprovante: apagado 30 dias depois da decisão sobre ele (aprovação automática, aprovação ou recusa por quem recebe, ou recusa por comprovante repetido). O comprovante em análise fica guardado até a decisão.
- Registro do comprovante (dados lidos, resultado das conferências, status, decisão, observação de quem recebe e identificador da transação): guardado sem prazo, para manter o histórico do pagamento e impedir o uso repetido do mesmo comprovante.
- Histórico de jogos, presenças, multas, valores e notificações: guardado sem prazo, porque faz parte do histórico do grupo. Na exclusão da conta, fica ligado a um perfil anônimo.
- Token do aparelho: apagado quando você sai da conta naquele aparelho ou exclui a conta.
- Registros de falha: apagados pelo Firebase Crashlytics em 90 dias.
- Dados de quem é convidado para a versão de teste: guardados pelo Firebase App Distribution até o fim do teste, quando são apagados a pedido do VoleiIn.

## 7. Exclusão da conta

Você pode excluir sua conta no app, em Perfil, Excluir conta, ou pedir a exclusão pelo contato@voleiin.com.br, do e-mail da conta. O passo a passo está em voleiin.com.br/excluir-conta.

A exclusão fica bloqueada enquanto você tiver valor a pagar ou a receber pendente ou em análise, for o último admin de um grupo, for o único admin ou quem recebe por um jogo aberto ou confirmado, ou estiver num jogo ainda não concluído que pode gerar um valor para você.

Na exclusão:

- Seu nome, apelido, foto, telefone, chave Pix e e-mail são apagados ou trocados por dados anônimos, e suas fotos são apagadas.
- Os tokens dos aparelhos, as preferências de notificação, as formas de login e as sessões são apagados.
- Você sai dos grupos e das listas dos jogos que ainda não começaram, sem multa, e seus pedidos de entrada pendentes são cancelados.
- O histórico de jogos, presenças, multas, valores, notificações e comprovantes continua para os outros participantes, ligado a um perfil anônimo chamado Usuário removido. Isso inclui os dados lidos dos comprovantes, como o nome e a chave Pix de quem recebeu.
- Seu e-mail fica livre para uma conta nova, sem ligação com a antiga.

## 8. Seus direitos

Pela LGPD, você pode pedir a confirmação de que tratamos seus dados, o acesso a eles, a correção, a anonimização ou a exclusão do que for desnecessário, a informação sobre com quem são compartilhados e a revisão de decisões tomadas só por meios automáticos.

No próprio app, você pode ver e corrigir seu perfil, ocultar o telefone, trocar a chave Pix, desligar categorias de notificação e excluir a conta. Para o resto, escreva para contato@voleiin.com.br, do e-mail da sua conta. A resposta chega em até 15 dias.

Se não ficar satisfeito com a resposta, você também pode reclamar à Autoridade Nacional de Proteção de Dados (ANPD).

## 9. Segurança

- Todas as conexões do app são criptografadas.
- Cada tabela do banco tem regras de acesso que só liberam os dados a quem pode vê-los, como descreve a seção 3.
- Os comprovantes ficam numa área privada e só abrem por links temporários.
- Senhas e chaves dos serviços ficam só no servidor, nunca no app.
- O VoleiIn não mantém cópia de segurança do banco de dados: se uma falha dos serviços usados apagar dados, eles podem não ser recuperáveis.

## 10. Menores de idade

O VoleiIn é só para maiores de 18 anos e não trata, de propósito, dados de crianças ou adolescentes. Se você souber de uma conta de menor de idade, avise pelo contato@voleiin.com.br.

## 11. Mudanças nesta Política

Quando o conteúdo desta Política mudar, sai uma nova versão. O app mostra a versão nova e pede o seu aceite antes de você continuar.

## 12. Contato

Assuntos de privacidade, pedidos e reclamações: contato@voleiin.com.br.
