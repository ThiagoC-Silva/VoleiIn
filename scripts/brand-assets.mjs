#!/usr/bin/env node
// Gera os PNGs do ícone, da notificação e do logo a partir dos vetores do
// responsável (docs/ui/referencias/lancamento/identidade-visual.md, "Entregue").
// Só roda à mão, quando o desenho muda; os PNGs gerados vão para o Git.
//
// Precisa do @resvg/resvg-js, fora do projeto:
//   npm i --prefix /tmp/resvg @resvg/resvg-js@2
//   NODE_PATH=/tmp/resvg/node_modules node scripts/brand-assets.mjs
// Depois, em app/: dart run flutter_launcher_icons
import { createRequire } from 'node:module';
import { mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const require = createRequire(import.meta.url);
const { Resvg } = require('@resvg/resvg-js');

const root = join(dirname(fileURLToPath(import.meta.url)), '..');
const src = join(root, 'docs/ui/referencias/lancamento');
const NAVY = '#192853';

/** Conteúdo do SVG sem a tag raiz e sem o primeiro retângulo (o fundo). */
function body(file) {
  const svg = readFileSync(join(src, file), 'utf8');
  const inner = svg.slice(svg.indexOf('>') + 1, svg.lastIndexOf('</svg>'));
  return inner.replace(
    /<rect width="\d+" height="\d+"( rx="\d+")? fill="#192853"\/>/,
    '',
  );
}

/** O `fill="none"` da raiz vale para o anel da bola, que não tem `fill`. */
const svg = (w, h, content, viewBox = `0 0 ${w} ${h}`) =>
  `<svg xmlns="http://www.w3.org/2000/svg" fill="none" width="${w}" height="${h}" viewBox="${viewBox}">${content}</svg>`;

/** Partes claras em branco e o azul vazado, numa máscara. */
const whiteMask = (content, w, h) =>
  `<defs><mask id="m" maskUnits="userSpaceOnUse" x="0" y="0" width="${w}" height="${h}"><rect width="${w}" height="${h}" fill="#000"/>${content
    .replaceAll(NAVY, '#000000')
    .replaceAll('#ECF4F7', '#FFFFFF')
    .replaceAll('#FFE14F', '#FFFFFF')}</mask></defs><rect width="${w}" height="${h}" fill="#FFF" mask="url(#m)"/>`;

function png(svgText, out, width) {
  mkdirSync(dirname(out), { recursive: true });
  const r = new Resvg(svgText, {
    fitTo: { mode: 'width', value: width },
    font: { loadSystemFonts: false },
  });
  writeFileSync(out, r.render().asPng());
  console.log(out.replace(root + '/', ''));
}

const icon = body('icon.svg');
const app = join(root, 'app');

// Ícone adaptativo e o ícone dos Androids antigos (flutter_launcher_icons).
png(svg(1024, 1024, icon), join(app, 'assets/icon/icon-foreground.png'), 1024);
png(
  svg(1024, 1024, whiteMask(icon, 1024, 1024)),
  join(app, 'assets/icon/icon-monochrome.png'),
  1024,
);
png(
  svg(1024, 1024, `<rect width="1024" height="1024" fill="${NAVY}"/>${icon}`),
  join(app, 'assets/icon/icon-full.png'),
  1024,
);

// Notificação: a silhueta do "Vi", com a bola como um círculo cheio (em 24 dp
// as costuras viram ruído). Símbolo de 559 × 373 dentro de 20 dp de 24.
const V = /<path d="M366[^"]*"/.exec(icon)[0];
const notification = `${V} fill="#FFF"/><rect x="659.142" y="479.199" width="96.1126" height="219.542" fill="#FFF"/><circle cx="707.198" cy="393.203" r="63.2" fill="#FFF"/>`;
const side = 559 / (20 / 24);
const nx = 215 - (side - 559) / 2;
const ny = 326 + 373 / 2 - side / 2;
for (const [dpi, px] of [
  ['mdpi', 24],
  ['hdpi', 36],
  ['xhdpi', 48],
  ['xxhdpi', 72],
  ['xxxhdpi', 96],
]) {
  png(
    svg(px, px, notification, `${nx} ${ny} ${side} ${side}`),
    join(app, `android/app/src/main/res/drawable-${dpi}/ic_notification.png`),
    px,
  );
}

// Logo sem o fundo, recortado no desenho (x 220 a 1312, y 200 a 456).
const logo = body('logo.svg');
const logoSvg = svg(1092, 256, logo, '220 200 1092 256');
writeFileSync(join(root, 'web/logo.svg'), logoSvg + '\n');
console.log('web/logo.svg');
// No app, só no bloco amarelo do login (design-system.md, 7.17; escolha do
// responsável em 08/12/2026): as letras em azul (onPrimary), e a bola mantém
// o disco azul e as costuras amarelas. Até 200 dp de largura.
const onPrimary = logo.replace(/<path[^>]*\/>/g, (el) => {
  if (el.includes('fill="#ECF4F7"')) return el.replace('#ECF4F7', NAVY);
  if (el.includes('fill="#FFE14F"') && !el.includes(`stroke="${NAVY}"`)) {
    return el.replace('#FFE14F', NAVY);
  }
  return el.replace('stroke="#ECF4F7"', `stroke="${NAVY}"`);
});
const onPrimarySvg = svg(1092, 256, onPrimary, '220 200 1092 256');
png(onPrimarySvg, join(app, 'assets/images/logo_on_primary.png'), 200);
png(onPrimarySvg, join(app, 'assets/images/2.0x/logo_on_primary.png'), 400);
png(onPrimarySvg, join(app, 'assets/images/3.0x/logo_on_primary.png'), 600);
