// Páginas públicas de voleiin.com.br (docs/ui/telas.md, seção 12;
// testes-referencia.md, seção 16): o leitor dos textos legais, as páginas e o
// rodapé. Roda com `deno test --allow-read`.
import { assert, assertEquals } from "jsr:@std/assert@1";
import { legalPageModel, parseLegal } from "./legal.js";

const dir = new URL(".", import.meta.url);
const read = (path) => Deno.readTextFile(new URL(path, dir));

Deno.test("WP06: parseLegal segue as regras do app", () => {
  const model = parseLegal(
    "# Título\r\n\r\nVersão 1.0 · em vigor desde 17/12/2026\n\nUm,\ndois.\n\n" +
      "## Seção\n### Sub\n- a\n-   b  \nfora\n\n**sinal** #### fica\n",
  );
  assertEquals(model.title, "Título");
  assertEquals(model.version, "Versão 1.0 · em vigor desde 17/12/2026");
  assertEquals(model.blocks, [
    { kind: "p", text: "Um, dois." },
    { kind: "h2", text: "Seção" },
    { kind: "h3", text: "Sub" },
    { kind: "ul", items: ["a", "b"] },
    { kind: "p", text: "fora" },
    { kind: "p", text: "**sinal** #### fica" },
  ]);
});

Deno.test("WP07: os dois documentos têm título, versão e seções", async () => {
  for (const name of ["terms_of_use", "privacy_policy"]) {
    const model = parseLegal(await read(`legal/${name}.md`));
    assert(model.title.endsWith("do VoleiIn"), model.title);
    assert(
      /^Versão \d+\.\d+ · em vigor desde \d{2}\/\d{2}\/\d{4}$/.test(
        model.version,
      ),
      model.version,
    );
    assert(model.blocks.some((b) => b.kind === "h2"), name);
  }
});

Deno.test("WP08: cada página aponta para o seu documento", async () => {
  assertEquals(legalPageModel("/termos"), {
    source: "/legal/terms_of_use.md",
  });
  assertEquals(legalPageModel("/privacidade/"), {
    source: "/legal/privacy_policy.md",
  });
  assertEquals(legalPageModel("/outra"), null);
  for (
    const [page, title] of [
      ["termos/index.html", "Termos de Uso do VoleiIn"],
      ["privacidade/index.html", "Política de Privacidade do VoleiIn"],
      ["excluir-conta/index.html", "Excluir sua conta do VoleiIn"],
    ]
  ) {
    const html = await read(page);
    assert(html.includes(`<title>${title}</title>`), page);
  }
});

Deno.test("WP09: logo, rodapé e aviso de teste em todas as páginas", async () => {
  for (
    const page of [
      "index.html",
      "termos/index.html",
      "privacidade/index.html",
      "excluir-conta/index.html",
    ]
  ) {
    const html = await read(page);
    assert(html.includes('src="/logo.svg"'), `${page}: logo`);
    assert(html.includes('href="/termos"'), `${page}: rodapé, termos`);
    assert(html.includes('href="/privacidade"'), `${page}: rodapé, política`);
    assert(html.includes('href="/style.css"'), `${page}: estilo`);
  }
  const invite = await read("index.html");
  // Até a fase da Google Play, o aviso de teste no lugar do botão (11.6).
  assert(invite.includes("O VoleiIn está em teste com os grupos de Parnaíba."));
  assert(!invite.includes("play.google.com"));
  const remove = await read("excluir-conta/index.html");
  assert(remove.includes("contato@voleiin.com.br"));
});
