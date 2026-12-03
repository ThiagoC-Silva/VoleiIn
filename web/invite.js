// Página de convite (docs/ui/telas.md, 11.6): só lê o tipo e o código do
// endereço, sem chamada a servidor e sem dado do grupo ou do jogo. As funções
// puras são testadas em Deno (invite_test.js, WP01 a WP03).

const KINDS = { g: "group", j: "game" };

/** O convite do caminho `/g/<codigo>` ou `/j/<codigo>`, com 12 letras ou
 * números e a barra no fim opcional, ou nulo. */
export function parseInvitePath(path) {
  const match = /^\/([gj])\/([0-9A-Za-z]{12})\/?$/.exec(path);
  return match ? { kind: KINDS[match[1]], code: match[2] } : null;
}

/** Se o navegador é do Android, pelo user agent. */
export function isAndroid(userAgent) {
  return /\bAndroid\b/i.test(userAgent);
}

/** O que a página mostra: o nome do título (docs/copy.md, 12.5), o código só
 * no convite de grupo e o aviso fora do Android. Fora de um convite, a
 * página genérica, sem título de convite e sem código. */
export function invitePageModel(path, userAgent) {
  const invite = parseInvitePath(path);
  return {
    title: invite === null
      ? null
      : invite.kind === "group"
      ? "webInviteGroupTitle"
      : "webInviteGameTitle",
    code: invite?.kind === "group" ? invite.code : null,
    androidOnly: !isAndroid(userAgent),
  };
}

/** Monta a página no navegador a partir do modelo. Os textos estão no
 * index.html; cada bloco aparece ou some pelo atributo `hidden`. */
export function renderInvitePage(doc, location, navigator) {
  const model = invitePageModel(location.pathname, navigator.userAgent);
  const show = (id, visible) => {
    doc.getElementById(id).hidden = !visible;
  };
  show("android-only", model.androidOnly);
  show("invite", model.title !== null);
  show("tap-again", model.title !== null);
  show("group-title", model.title === "webInviteGroupTitle");
  show("game-title", model.title === "webInviteGameTitle");
  show("group-icon", model.title === "webInviteGroupTitle");
  show("game-icon", model.title === "webInviteGameTitle");
  show("group-code", model.code !== null);
  if (model.code === null) return;

  doc.getElementById("code").textContent = model.code;
  const button = doc.getElementById("copy");
  const label = doc.getElementById("copy-label");
  const original = label.textContent;
  button.addEventListener("click", async () => {
    try {
      await navigator.clipboard.writeText(model.code);
    } catch {
      return;
    }
    label.textContent = button.dataset.copied;
    setTimeout(() => {
      label.textContent = original;
    }, 2000);
  });
}
