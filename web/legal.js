// Termos e Política em voleiin.com.br (docs/ui/telas.md, 12.1): lê o Markdown
// simples de docs/legal/README.md (D14), com as mesmas regras do leitor do
// app (app/lib/features/auth/domain/legal_markdown.dart).

const PAGES = {
  "/termos": "/legal/terms_of_use.md",
  "/privacidade": "/legal/privacy_policy.md",
};

/** Qual arquivo a página mostra, pelo endereço; nulo fora das duas. */
export function legalPageModel(path) {
  const source = PAGES[path.replace(/\/+$/, "")];
  return source === undefined ? null : { source };
}

/** A linha 1 é o título, a 3 é a versão, e o resto vira blocos. */
export function parseLegal(source) {
  const lines = source.replaceAll("\r\n", "\n").split("\n").map((l) =>
    l.trimEnd()
  );
  const first = lines[0] ?? "";
  const title = first.startsWith("# ") ? first.slice(2).trim() : first;
  const version = (lines[2] ?? "").trim();

  const blocks = [];
  let paragraph = [];
  let items = [];
  const flush = () => {
    if (paragraph.length > 0) {
      blocks.push({ kind: "p", text: paragraph.join(" ") });
      paragraph = [];
    }
    if (items.length > 0) {
      blocks.push({ kind: "ul", items });
      items = [];
    }
  };

  for (const line of lines.slice(3)) {
    if (line.trim() === "") {
      flush();
    } else if (line.startsWith("### ")) {
      flush();
      blocks.push({ kind: "h3", text: line.slice(4).trim() });
    } else if (line.startsWith("## ")) {
      flush();
      blocks.push({ kind: "h2", text: line.slice(3).trim() });
    } else if (line.startsWith("- ")) {
      if (paragraph.length > 0) flush();
      items.push(line.slice(2).trim());
    } else {
      if (items.length > 0) flush();
      paragraph.push(line.trim());
    }
  }
  flush();
  return { title, version, blocks };
}

/** Monta o documento no `#doc`. Só `textContent`: nada do arquivo vira HTML. */
function render(doc, model) {
  const root = doc.getElementById("doc");
  const el = (tag, text, cls) => {
    const node = doc.createElement(tag);
    if (text !== undefined) node.textContent = text;
    if (cls) node.className = cls;
    return node;
  };
  root.append(el("h1", model.title), el("p", model.version, "version"));
  for (const block of model.blocks) {
    if (block.kind === "ul") {
      const list = el("ul");
      for (const item of block.items) list.append(el("li", item));
      root.append(list);
    } else {
      root.append(el(block.kind, block.text));
    }
  }
}

/** Carrega o arquivo da página; se falhar, mostra `webLegalLoadError`. */
export async function renderLegalPage(doc, location, fetcher) {
  const model = legalPageModel(location.pathname);
  try {
    if (model === null) throw new Error("página sem documento");
    const response = await fetcher(model.source);
    if (!response.ok) throw new Error(`HTTP ${response.status}`);
    render(doc, parseLegal(await response.text()));
  } catch {
    doc.getElementById("load-error").hidden = false;
  } finally {
    doc.getElementById("loading").hidden = true;
  }
}
