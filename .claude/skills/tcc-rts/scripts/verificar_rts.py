#!/usr/bin/env python3
"""Verificador do RTS (TCC TADS IFPI Parnaíba).

Uso:
    python3 verificar_rts.py <arquivo.docx | arquivo.md | pasta-com-.md> [--sem-dicas]

Lê o .docx do modelo (estilos Texto, Heading1-3, Caption, Fonte, Orientacao...),
o texto do Google Doc do RTS salvo em .md (o que o read_file_content do Google
Drive devolve, reconhecido pelos links do sumário) ou textos Markdown nas
convenções da skill tcc-rts, e aponta problemas de estrutura, tom, ABNT e dados
sensíveis. Só usa a biblioteca padrão do Python.

Níveis: ERRO (corrigir antes de entregar), AVISO (provável problema), DICA (estilo).
"""
import re
import sys
import zipfile
from pathlib import Path
from xml.etree import ElementTree as ET

W = '{http://schemas.openxmlformats.org/wordprocessingml/2006/main}'

# ---------------------------------------------------------------- leitura


def ler_docx(caminho):
    """Retorna lista de (estilo, texto, destaque_amarelo)."""
    z = zipfile.ZipFile(caminho)
    raiz = ET.fromstring(z.read('word/document.xml'))
    corpo = raiz.find(W + 'body')
    itens = []

    def texto(el):
        return ''.join(t.text or '' for t in el.iter(W + 't'))

    def estilo(p):
        s = p.find(f'{W}pPr/{W}pStyle')
        return s.get(W + 'val') if s is not None else ''

    def amarelo(p):
        for h in p.iter(W + 'highlight'):
            if h.get(W + 'val') == 'yellow':
                return True
        return False

    for el in corpo:
        if el.tag == W + 'p':
            itens.append((estilo(el), texto(el), amarelo(el)))
        elif el.tag == W + 'tbl':
            for tr in el.iter(W + 'tr'):
                linha = ' | '.join(texto(tc) for tc in tr.iter(W + 'tc'))
                destaque = any(amarelo(p) for p in tr.iter(W + 'p'))
                itens.append(('Tabela', linha, destaque))
    return itens


RE_CAPTION = re.compile(r'^\s*(Figura|Quadro|Tabela)\s+(\d+)\s*[–—-]\s*\S')


RE_LINK_SUMARIO = re.compile(r'^\[.*\]\(https://docs\.google\.com/document/[^)]*\)$')
RE_ESCAPE = re.compile(r'\\([\\\[\]*_#.`|()!+\-])')
RE_CAIXA = re.compile(r'^\*{3}(ORIENTAÇÃO|NO VOLEIIN):\*{3}')


def _desescapar(s):
    for _ in range(3):
        novo = RE_ESCAPE.sub(r'\1', s)
        if novo == s:
            break
        s = novo
    return s


def linhas_gdoc(texto):
    """Normaliza o Markdown que o Google Drive devolve para o Google Doc do RTS.

    Tira o sumário (linhas que são só links para o próprio documento), desfaz os
    escapes (\\[, \\*, \\_ ...), tira o negrito dos títulos e transforma as caixas
    de orientação (***ORIENTAÇÃO:*** e ***NO VOLEIIN:***, com as linhas em itálico
    que as seguem) em linhas marcadas com o prefixo do estilo Orientacao.
    """
    saida = []
    em_caixa = False
    for linha in texto.splitlines():
        s = linha.strip()
        if RE_LINK_SUMARIO.match(s):
            continue
        if RE_CAIXA.match(s):
            em_caixa = True
            saida.append('\x00ORIENTACAO ' + s)
            continue
        if em_caixa:
            if not s:
                continue
            if s.startswith('*') and s.endswith('*') and not s.startswith('**') and not s.startswith('*\\['):
                saida.append('\x00ORIENTACAO ' + s)
                continue
            em_caixa = False
        s = _desescapar(s)
        if s.startswith('#'):
            s = s.replace('**', '')
        elif s.startswith('|'):
            s = s.replace('**', '')
        if 'COMO USAR ESTE MODELO' in s.upper():
            saida.append('\x00TITULOPRE ' + s.strip('* '))
            continue
        if s.strip('* ') == '':
            continue
        saida.append(s)
    return saida


def ler_md(caminho):
    itens = []
    em_comentario = False
    em_codigo = False
    texto = Path(caminho).read_text(encoding='utf-8')
    linhas = linhas_gdoc(texto) if 'docs.google.com/document/' in texto else texto.splitlines()
    for linha in linhas:
        if linha.startswith('\x00ORIENTACAO '):
            itens.append(('Orientacao', linha[len('\x00ORIENTACAO '):], False))
            continue
        if linha.startswith('\x00TITULOPRE '):
            itens.append(('TituloPre', linha[len('\x00TITULOPRE '):], False))
            continue
        s = linha.strip()
        if '<!--' in s and 'PENDÊNCIAS' in s.upper():
            break  # bloco de pendências não vai para o documento
        if s.startswith('<!--'):
            em_comentario = '-->' not in s
            continue
        if em_comentario:
            em_comentario = '-->' not in s
            continue
        if s.startswith('```'):
            em_codigo = not em_codigo
            continue
        if em_codigo:
            itens.append(('Codigo', linha, False))
            continue
        if not s or s == '---':
            continue
        if s.startswith('#'):
            nivel = len(s) - len(s.lstrip('#'))
            itens.append((f'Heading{min(nivel, 3)}', s.lstrip('#').strip(), False))
        elif RE_CAPTION.match(s):
            itens.append(('Caption', s, False))
        elif s.lower().startswith('fonte:'):
            itens.append(('Fonte', s, False))
        elif s.startswith('|'):
            if re.fullmatch(r'\|[\s\-:|]+\|?', s):
                continue
            itens.append(('Tabela', s, False))
        elif s.startswith('>'):
            itens.append(('Texto', s.lstrip('> ').strip(), False))
        else:
            itens.append(('Texto', s, False))
    return itens


# ---------------------------------------------------------------- regras

FUTURO = re.compile(r'\b(irá|irão|iremos|irei|será (?:desenvolvid|implementad|criad|feit|utilizad)\w*|serão (?:desenvolvid|implementad|criad|feit|utilizad)\w*)\b', re.I)
PRIMEIRA = re.compile(r'\b(eu|nós|nosso|nossa|nossos|nossas|meu|minha|meus|minhas|desenvolvi|implementei|utilizei|usei|escolhi|criei|realizei|fiz|desenvolvemos|implementamos|utilizamos|usamos|escolhemos|criamos|realizamos|fizemos|podemos|vemos)\b', re.I)
PROIBIDAS = [
    (re.compile(r'este trabalho tem (?:como|por) objetivo', re.I), 'objetivo deve começar pelo verbo no infinitivo ("Desenvolver…")'),
    (re.compile(r'funcion(?:ou|a) (?:corretamente|perfeitamente|bem)', re.I), 'teste vago: informe ferramenta, cenário e resultado medido'),
    (re.compile(r'testamos', re.I), 'teste vago e em 1ª pessoa'),
    (re.compile(r'porque (?:aprendemos|aprendi|conhec[ií]amos|j[aá] conhec)', re.I), 'justificativa não técnica para tecnologia'),
    (re.compile(r'\b(?:imagem|figura|tabela|quadro) (?:abaixo|acima)\b|\b(?:abaixo|acima) (?:a|o) (?:figura|imagem|quadro)', re.I), 'use o número da ilustração ("A Figura N apresenta…")'),
    (re.compile(r'\b(?:nos dias (?:de )?hoje|hoje em dia|com o avanço da tecnologia)\b', re.I), 'clichê de abertura: troque por um dado com citação'),
    (re.compile(r'de suma importância', re.I), 'ênfase vazia: diga o porquê'),
    (re.compile(r'\ba nível de\b', re.I), '"a nível de" → "em", "no âmbito de"'),
    (re.compile(r'\bsendo que\b', re.I), '"sendo que" → "e", "pois"'),
    (re.compile(r'citado na p\.', re.I), 'artefato de abnTeX: remova "Citado na p."'),
    (re.compile(r'\bcap[ií]tulos?\b', re.I), 'NBR 14724:2024: trabalho acadêmico não se divide em capítulos — use "seção"'),
    (re.compile(r'\bgrifo do autor\b', re.I), 'NBR 10520:2023: use "grifo próprio" (ou "grifo nosso")'),
    (re.compile(r'\(\s*[A-ZÁÉÍÓÚÂÊÔÃÕÇ]{3,}(?:\s+[A-ZÁÉÍÓÚÂÊÔÃÕÇ]{2,})*,\s*\d{4}', 0), 'NBR 10520:2023: no parêntese, só a inicial maiúscula — "(Silva, 2025)" (ignore se for sigla de entidade, ex.: IBGE)'),
]
ENCHIMENTO = re.compile(r'\b(robust[oa]s?|extremamente|significativamente|de forma eficiente|eficaz(?:mente)?|intuitiv[oa]s?|modern[oa]s?|inovador[a]?|fundamental|essencial|crucial|garantindo|proporcionando|promovendo|possibilitando|contribuindo)\b', re.I)
SENSIVEL = [
    (re.compile(r'\b[a-z0-9]{20}\.supabase\.co\b', re.I), 'URL com a referência do projeto Supabase'),
    (re.compile(r'\beyJ[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}'), 'token JWT / chave do Supabase'),
    (re.compile(r'\bsk-ant-[A-Za-z0-9_-]{8,}'), 'chave da Claude API'),
    (re.compile(r'\bsb_(?:publishable|secret)_[A-Za-z0-9_-]{8,}'), 'chave do Supabase'),
    (re.compile(r'\b\d{3}\.\d{3}\.\d{3}-\d{2}\b'), 'CPF'),
    (re.compile(r'\b(?:[0-9A-F]{2}:){15,}[0-9A-F]{2}\b'), 'impressão digital de certificado'),
    (re.compile(r'-----BEGIN [A-Z ]*PRIVATE KEY-----'), 'chave privada'),
    (re.compile(r'"private_key"\s*:'), 'conta de serviço (JSON)'),
]
EMAIL = re.compile(r'\b[\w.+-]+@[\w-]+\.[\w.]+\b')
SIGLA = re.compile(r'\b([A-Z][A-Z0-9]{1,5}s?)\b')
SIGLAS_IGNORAR = {
    'PARNAÍBA', 'PIAUÍ', 'CAMPUS', 'INSTITUTO', 'FEDERAL', 'RESUMO', 'ABSTRACT', 'SUMÁRIO', 'LISTA', 'DE', 'E', 'DO', 'DA',
    'OU', 'A', 'O', 'EM', 'II', 'III', 'IV', 'VI', 'VII', 'NO', 'NA', 'OS', 'AS', 'UM', 'PI', 'OK', 'ID', 'IDS', 'PNG',
    'PDF', 'SHA', 'DNS', 'HTTP', 'HTTPS', 'APK', 'AAB', 'SDK', 'BRL', 'R', 'S', 'L', 'M', 'N', 'CT', 'UC', 'CF', 'NOTE',
}
VERBO_INF = re.compile(r'^(?:[a-z]\)\s*)?([A-Za-zÀ-ú]+(?:ar|er|ir|or|ôr))\b', re.I)


class Relatorio:
    def __init__(self):
        self.itens = []

    def add(self, nivel, local, msg):
        self.itens.append((nivel, local, msg))

    def imprimir(self, dicas=True):
        ordem = {'ERRO': 0, 'AVISO': 1, 'DICA': 2}
        mostrados = [i for i in self.itens if dicas or i[0] != 'DICA']
        for nivel, local, msg in sorted(mostrados, key=lambda i: ordem[i[0]]):
            print(f'[{nivel}] {local}: {msg}')
        cont = {n: sum(1 for i in self.itens if i[0] == n) for n in ordem}
        print(f'\nResumo: {cont["ERRO"]} erro(s), {cont["AVISO"]} aviso(s), {cont["DICA"]} dica(s).')
        return cont['ERRO']


def trecho(t, m, raio=40):
    a, b = max(0, m.start() - raio), min(len(t), m.end() + raio)
    return ('…' if a else '') + t[a:b].strip() + ('…' if b < len(t) else '')


def verificar(itens, nome, rel):
    secao = 'início'
    figuras, quadros = [], []
    texto_corrido = []          # (secao, texto) só de corpo
    siglas_definidas = set()
    siglas_lista = set()
    em_lista_siglas = False
    contagem_enchimento = 0
    pre_textual = True

    for idx, (est, txt, amarelo) in enumerate(itens):
        t = txt.strip()
        if not t and not amarelo:
            continue
        local = f'{nome} › {secao}'

        if est in ('Orientacao', 'OrientacaoProjeto') or (est == 'TituloPre' and 'COMO USAR' in t.upper()):
            rel.add('ERRO', local, f'caixa de orientação ainda no documento: "{t[:70]}…"')
            continue
        if est.startswith('Heading') or est == 'TituloPre':
            secao = t[:60]
            em_lista_siglas = 'SIGLAS' in t.upper()
            # corpo textual começa na primeira seção numerada (1 INTRODUÇÃO no .docx;
            # qualquer seção numerada num rascunho avulso)
            if re.match(r'^\d', t):
                pre_textual = False
            elif est == 'TituloPre' or t.upper() in ('RESUMO', 'ABSTRACT', 'SUMÁRIO'):
                pre_textual = True
            if amarelo:
                rel.add('ERRO', local, f'destaque amarelo não removido: "{t[:70]}"')
            for m in re.finditer(r'\[[^\]]{2,}\]', t):
                rel.add('ERRO', local, f'campo não preenchido: {m.group(0)[:80]}')
            continue
        if amarelo:
            rel.add('ERRO', local, f'destaque amarelo não removido: "{t[:70]}"')
        for m in re.finditer(r'\[[^\]]{2,}\]', t):
            if est == 'Codigo':
                continue
            rel.add('ERRO', local, f'campo não preenchido: {m.group(0)[:80]}')

        if est == 'Tabela' and em_lista_siglas:
            cel = [c.strip() for c in t.strip('|').split('|')]
            if cel and cel[0]:
                siglas_lista.add(cel[0])
            continue

        if est == 'Caption':
            m = RE_CAPTION.match(t)
            if m:
                tipo, num = m.group(1), int(m.group(2))
                (figuras if tipo == 'Figura' else quadros if tipo == 'Quadro' else []).append((num, idx, local, tipo))
                if t.endswith('.'):
                    rel.add('DICA', local, f'legenda não leva ponto final: "{t[:60]}"')
            elif re.match(r'^\s*(Figura|Quadro|Tabela)\s+\d+', t):
                rel.add('AVISO', local, f'legenda fora do padrão "Figura N – Título" (use travessão –): "{t[:60]}"')
            continue
        if est == 'Fonte':
            if not re.search(r'\(\d{4}\)|\d{4}\)?\.?$|\(\[ano\]\)', t):
                rel.add('AVISO', local, f'"Fonte:" sem ano: "{t[:70]}"')
            continue
        if est in ('Codigo', 'Tabela', 'Referencia'):
            for rx, desc in SENSIVEL:
                if rx.search(t):
                    rel.add('ERRO', local, f'possível dado sensível ({desc}): "{trecho(t, rx.search(t))}"')
            continue

        # ---- texto corrido
        texto_corrido.append((secao, t, idx))
        for m in re.finditer(r'\(([A-Z][A-Z0-9]{1,6})s?\)', t):
            siglas_definidas.add(m.group(1))
        for rx, desc in SENSIVEL:
            m = rx.search(t)
            if m:
                rel.add('ERRO', local, f'possível dado sensível ({desc}): "{trecho(t, m)}"')
        m = EMAIL.search(t)
        if m and 'exemplo' not in m.group(0):
            rel.add('AVISO', local, f'e-mail no texto (confirme se pode ficar público): {m.group(0)}')
        if pre_textual:
            continue
        sec_up = secao.upper()
        if not sec_up.startswith('5') and 'CONSIDERA' not in sec_up:
            m = FUTURO.search(t)
            if m:
                rel.add('AVISO', local, f'verbo no futuro (use o presente): "{trecho(t, m)}"')
        m = PRIMEIRA.search(t)
        if m:
            rel.add('AVISO', local, f'primeira pessoa (use a forma impessoal): "{trecho(t, m)}"')
        for rx, desc in PROIBIDAS:
            m = rx.search(t)
            if m:
                rel.add('AVISO', local, f'{desc}: "{trecho(t, m)}"')
        for m in ENCHIMENTO.finditer(t):
            contagem_enchimento += 1
            rel.add('DICA', local, f'possível enchimento — troque o adjetivo/gerúndio pelo fato: "{trecho(t, m, 30)}"')
        palavras = len(t.split())
        for frase in re.split(r'(?<=[.!?])\s+', t):
            if len(frase.split()) > 45:
                rel.add('DICA', local, f'frase com {len(frase.split())} palavras; considere dividir: "{frase[:70]}…"')
        if palavras > 220:
            rel.add('DICA', local, f'parágrafo com {palavras} palavras; considere dividir')

    # ---- numeração e fonte das ilustrações
    for lista, nome_tipo in ((figuras, 'Figura'), (quadros, 'Quadro')):
        esperados = list(range(1, len(lista) + 1))
        numeros = [n for n, *_ in lista]
        if numeros != esperados:
            rel.add('AVISO', nome, f'numeração de {nome_tipo} fora de sequência: {numeros}')
        for num, idx, local, tipo in lista:
            # As linhas do quadro não contam na janela: um quadro longo tem a fonte
            # depois da última linha, não nas 7 primeiras.
            prox = [(e, x) for e, x, _ in itens[idx + 1:] if e != 'Tabela'][:7]
            if not any(e == 'Fonte' for e, _ in prox):
                rel.add('ERRO', local, f'{tipo} {num} sem linha "Fonte:" logo abaixo')
            anterior = ' '.join(x for e, x, _ in itens[max(0, idx - 15): idx] if e not in ('Caption', 'Fonte'))
            if not re.search(rf'\b{tipo}s?\s+(?:\d+\s*(?:e|a|,)\s*)*{num}\b', anterior, re.I):
                todos = ' '.join(x for _, x, _ in texto_corrido)
                if not re.search(rf'\b{tipo}\s+{num}\b', todos):
                    art = 'o' if tipo == 'Quadro' else 'a'
                    rel.add('AVISO', local, f'{tipo} {num} não é citad{art} no texto (anuncie antes: "{art.upper()} {tipo} {num} apresenta…")')
            if tipo == 'Figura':
                depois = []
                for e, x, _ in itens[idx + 1: idx + 10]:
                    if e == 'Caption' or e.startswith('Heading'):
                        break
                    if e == 'Texto' and not x.strip().startswith('[') and len(x.split()) >= 15:
                        depois.append(x)
                if not depois:
                    rel.add('AVISO', local, f'Figura {num} sem parágrafo de análise depois (regra de ouro: diagrama sem texto é entrega incompleta)')

    # ---- resumo e palavras-chave
    def bloco(titulo):
        dentro, out = False, []
        for est, txt, _ in itens:
            t = txt.strip()
            if (est.startswith('Heading') or est == 'TituloPre') or t.upper() in ('RESUMO', 'ABSTRACT'):
                if dentro:
                    break
                dentro = t.upper().startswith(titulo)
                continue
            if dentro and est not in ('Orientacao', 'OrientacaoProjeto') and t:
                out.append(t)
        return out

    for titulo, chave in (('RESUMO', 'palavras-chave'), ('ABSTRACT', 'keywords')):
        b = bloco(titulo)
        if not b:
            continue
        corpo = [x for x in b if not x.lower().startswith(chave)]
        kw = [x for x in b if x.lower().startswith(chave)]
        n = sum(len(x.split()) for x in corpo)
        if corpo and not corpo[0].startswith('['):
            if len(corpo) > 1:
                rel.add('AVISO', f'{nome} › {titulo}', f'{titulo.lower()} deve ser parágrafo único ({len(corpo)} parágrafos)')
            if not 150 <= n <= 500:
                rel.add('ERRO', f'{nome} › {titulo}', f'{titulo.lower()} com {n} palavras (exigido: 150 a 500)')
            if titulo == 'RESUMO':
                for m in re.finditer(r'\b([A-Z]{2,6})\b', ' '.join(corpo)):
                    s = m.group(1)
                    if s not in SIGLAS_IGNORAR and f'({s})' not in ' '.join(corpo):
                        rel.add('AVISO', f'{nome} › RESUMO', f'sigla sem explicação no resumo: {s}')
                        break
        if kw and not kw[0].count('['):
            termos = [x.strip() for x in kw[0].split(':', 1)[-1].strip().rstrip('.').split(';') if x.strip()]
            if not 3 <= len(termos) <= 5:
                rel.add('ERRO', f'{nome} › {titulo}', f'{len(termos)} palavras-chave (exigido: 3 a 5, separadas por ;)')
            if not kw[0].rstrip().endswith('.'):
                rel.add('AVISO', f'{nome} › {titulo}', 'palavras-chave devem terminar com ponto final')

    # ---- objetivos
    sec_obj = None
    gerais, especificos = [], []
    for est, txt, _ in itens:
        t = txt.strip()
        if est.startswith('Heading'):
            u = t.upper()
            sec_obj = 'geral' if re.search(r'1\.1\.1|\bGERAL\b', u) else 'esp' if re.search(r'1\.1\.2|ESPEC[IÍ]FICOS', u) else None
            continue
        if est in ('Texto',) and t and not t.startswith('[') and sec_obj:
            (gerais if sec_obj == 'geral' else especificos).append(t)
    if gerais:
        g = gerais[0]
        if not VERBO_INF.match(g):
            rel.add('AVISO', f'{nome} › 1.1.1 Geral', f'objetivo geral deve começar por verbo no infinitivo: "{g[:60]}"')
        if len(re.findall(r'[.!?](?:\s|$)', g)) > 1 or len(gerais) > 1:
            rel.add('AVISO', f'{nome} › 1.1.1 Geral', 'objetivo geral deve ser uma única frase')
    alineas = [e for e in especificos if re.match(r'^(?:[a-z]\)|[-*•●]|\d+[.)])?\s*\S', e)]
    if especificos:
        itens_esp = [e for e in alineas if not e.endswith(':')]
        if not 4 <= len(itens_esp) <= 7:
            rel.add('AVISO', f'{nome} › 1.1.2 Específicos', f'{len(itens_esp)} objetivos específicos (recomendado: 4 a 7)')
        for e in itens_esp:
            limpo = re.sub(r'^(?:[a-z]\)|[-*•●]|\d+[.)])\s*', '', e)
            if not VERBO_INF.match(limpo):
                rel.add('AVISO', f'{nome} › 1.1.2 Específicos', f'objetivo específico deve começar por verbo no infinitivo: "{limpo[:60]}"')

    # ---- siglas
    usadas = {}
    for sec, t, _ in texto_corrido:
        for m in SIGLA.finditer(t):
            s = m.group(1)
            base = s[:-1] if s.endswith('s') and len(s) > 3 else s
            if base in SIGLAS_IGNORAR or base.isdigit() or re.fullmatch(r'(RF|RNF|RN|CT|UC|CF|ADR)\d*', base) and base not in ('RF', 'RNF', 'RN', 'ADR'):
                continue
            if re.fullmatch(r'[A-Z]+\d+', base):
                continue
            usadas.setdefault(base, sec)
    if siglas_lista:
        for s, sec in sorted(usadas.items()):
            if s not in siglas_lista and len(s) >= 2:
                rel.add('DICA', nome, f'sigla "{s}" aparece no texto (seção {sec[:30]}) mas não está na lista de siglas')
        for s in sorted(siglas_lista):
            if s not in usadas and not s.startswith('['):
                rel.add('DICA', nome, f'sigla "{s}" está na lista mas não aparece no texto')
    for s, sec in sorted(usadas.items()):
        if s not in siglas_definidas and s not in siglas_lista and len(s) >= 3:
            rel.add('DICA', nome, f'sigla "{s}" usada sem definição por extenso na primeira menção (seção {sec[:30]})')

    if contagem_enchimento > 15:
        rel.add('AVISO', nome, f'{contagem_enchimento} ocorrências de adjetivos/gerúndios de enchimento; reveja a densidade do texto')


def main():
    args = [a for a in sys.argv[1:] if not a.startswith('--')]
    dicas = '--sem-dicas' not in sys.argv
    if not args:
        print(__doc__)
        sys.exit(2)
    alvo = Path(args[0])
    rel = Relatorio()
    if alvo.is_dir():
        arquivos = sorted(alvo.glob('*.md'))
        itens = []
        for a in arquivos:
            itens.extend(ler_md(a))
        verificar(itens, alvo.name + '/', rel)
    elif alvo.suffix.lower() == '.docx':
        verificar(ler_docx(alvo), alvo.name, rel)
    else:
        verificar(ler_md(alvo), alvo.name, rel)
    erros = rel.imprimir(dicas)
    sys.exit(1 if erros else 0)


if __name__ == '__main__':
    main()
