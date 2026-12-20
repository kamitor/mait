// Checks every internal link, asset and #fragment in dist/. Run after `npm run build`.
import { readdirSync, readFileSync, statSync, existsSync } from 'node:fs';
import { join, dirname, resolve, posix } from 'node:path';

const DIST = resolve('dist');
const BASE = '/mait';
const files = [];
(function walk(d) {
  for (const f of readdirSync(d)) {
    const p = join(d, f);
    statSync(p).isDirectory() ? walk(p) : p.endsWith('.html') && files.push(p);
  }
})(DIST);

const errors = [];
let checked = 0;
const idCache = new Map();
const idsOf = (file) => {
  if (!idCache.has(file)) {
    const html = readFileSync(file, 'utf8');
    idCache.set(file, new Set([...html.matchAll(/\sid=["']([^"']+)["']/g)].map((m) => m[1])));
  }
  return idCache.get(file);
};

for (const file of files) {
  const html = readFileSync(file, 'utf8');
  const pageUrl = BASE + '/' + file.slice(DIST.length + 1).replace(/index\.html$/, '');
  const refs = [];
  for (const m of html.matchAll(/\s(?:href|src|action)=["']([^"']*)["']/g)) refs.push(m[1]);
  for (const m of html.matchAll(/\ssrcset=["']([^"']*)["']/g)) for (const s of m[1].split(',')) refs.push(s.trim().split(/\s+/)[0]);
  for (const ref of refs) {
    if (!ref || /^(mailto:|tel:|javascript:|data:)/.test(ref)) continue;
    if (/^(https?:)?\/\//.test(ref)) {
      if (/^(https?:)?\/\/(fonts|cdn|unpkg|cdnjs|ajax)\./.test(ref)) errors.push(`${pageUrl}: external CDN/font ${ref}`);
      continue; // external links are not fetched
    }
    checked++;
    const [pathPart, frag] = ref.split('#');
    let target = pathPart;
    if (target === '') target = pageUrl; // pure fragment
    else if (target.startsWith('/')) {
      if (target !== BASE && !target.startsWith(BASE + '/')) { errors.push(`${pageUrl}: root link without base path: ${ref}`); continue; }
    } else target = posix.join(posix.dirname(pageUrl.endsWith('/') ? pageUrl + 'x' : pageUrl), target) + (target.endsWith('/') ? '/' : '');
    const rel = target.slice(BASE.length).replace(/^\//, '');
    let fsPath = join(DIST, rel);
    if (target.endsWith('/') || (existsSync(fsPath) && statSync(fsPath).isDirectory())) fsPath = join(fsPath, 'index.html');
    if (!existsSync(fsPath)) { errors.push(`${pageUrl}: broken link ${ref} -> ${fsPath}`); continue; }
    if (frag && fsPath.endsWith('.html') && !idsOf(fsPath).has(frag)) errors.push(`${pageUrl}: missing fragment #${frag} in ${rel || '/'}`);
  }
  if (pageUrl.startsWith(BASE + '/simulaties/') && html.includes('quarto-ojs')) {
    // Quarto/OJS simulation pages: local scripts are allowed, external ones are not.
    for (const m of html.matchAll(/<script[^>]*\ssrc=["'](https?:)?\/\/[^"']+/gi)) errors.push(`${pageUrl}: external script ${m[0].slice(-60)}`);
  } else if (/<script/i.test(html)) errors.push(`${pageUrl}: contains <script>`);
}
console.log(`pages: ${files.length}, internal references checked: ${checked}, errors: ${errors.length}`);
for (const e of errors) console.log('  ✗ ' + e);
process.exit(errors.length ? 1 : 0);
