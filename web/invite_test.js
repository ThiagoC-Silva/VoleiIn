// Cenários WP01 a WP05 de docs/testes-referencia.md, seção 16.4: as funções
// puras de invite.js e os arquivos estáticos da página de convite
// (docs/ui/telas.md, 11.6).
import { assert, assertEquals } from "jsr:@std/assert@1";
import { invitePageModel, isAndroid, parseInvitePath } from "./invite.js";

const androidChrome =
  "Mozilla/5.0 (Linux; Android 14; Pixel 8) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Mobile Safari/537.36";
const iphoneSafari =
  "Mozilla/5.0 (iPhone; CPU iPhone OS 18_1 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.1 Mobile/15E148 Safari/604.1";
const windowsChrome =
  "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36";
const macSafari =
  "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.1 Safari/605.1.15";

const dir = new URL(".", import.meta.url);

Deno.test("WP01: parseInvitePath", () => {
  assertEquals(parseInvitePath("/g/VoleiQuinta1"), {
    kind: "group",
    code: "VoleiQuinta1",
  });
  assertEquals(parseInvitePath("/j/JogoAvulso01/"), {
    kind: "game",
    code: "JogoAvulso01",
  });
  for (
    const path of [
      "/j/JogoAvulso0",
      "/j/Jogo-Avulso1",
      "/x/JogoAvulso01",
      "/",
      "/j/",
    ]
  ) {
    assertEquals(parseInvitePath(path), null, path);
  }
});

Deno.test("WP02: isAndroid", () => {
  assertEquals(isAndroid(androidChrome), true);
  assertEquals(isAndroid(iphoneSafari), false);
  assertEquals(isAndroid(windowsChrome), false);
  assertEquals(isAndroid(macSafari), false);
});

Deno.test("WP03: invitePageModel", () => {
  assertEquals(invitePageModel("/g/VoleiQuinta1", androidChrome), {
    title: "webInviteGroupTitle",
    code: "VoleiQuinta1",
    androidOnly: false,
  });
  assertEquals(invitePageModel("/j/JogoAvulso01", androidChrome), {
    title: "webInviteGameTitle",
    code: null,
    androidOnly: false,
  });
  assertEquals(invitePageModel("/j/JogoAvulso01", iphoneSafari), {
    title: "webInviteGameTitle",
    code: null,
    androidOnly: true,
  });
  assertEquals(invitePageModel("/x", androidChrome), {
    title: null,
    code: null,
    androidOnly: false,
  });
});

Deno.test("WP04: .well-known/assetlinks.json", async () => {
  const text = await Deno.readTextFile(
    new URL(".well-known/assetlinks.json", dir),
  );
  const statements = JSON.parse(text);
  assert(Array.isArray(statements));
  assertEquals(statements.length, 1);
  const [statement] = statements;
  assertEquals(statement.relation, [
    "delegate_permission/common.handle_all_urls",
  ]);
  assertEquals(statement.target.namespace, "android_app");
  assertEquals(statement.target.package_name, "br.com.voleiin");
  const prints = statement.target.sha256_cert_fingerprints;
  assert(Array.isArray(prints) && prints.length >= 1);
  for (const print of prints) {
    assert(/^[0-9A-F]{2}(:[0-9A-F]{2}){31}$/.test(print), print);
  }
});

Deno.test("WP05: _redirects", async () => {
  const text = await Deno.readTextFile(new URL("_redirects", dir));
  const rules = text
    .split("\n")
    .map((line) => line.trim())
    .filter((line) => line !== "" && !line.startsWith("#"))
    .map((line) => line.split(/\s+/));
  assertEquals(rules, [
    ["/g/*", "/", "200"],
    ["/j/*", "/", "200"],
  ]);
  for (const [from, to] of rules) {
    assert(!from.startsWith("/.well-known"), from);
    assert(from !== "/*", from);
    // A Cloudflare tira o .html e o /index do destino e recusa a regra como
    // laço infinito (erro 100324, visto no primeiro deploy em 03/12/2026).
    assert(!/(\.html|\/index)$/.test(to), to);
  }
});
