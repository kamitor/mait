// Checks every external link in the built pitch pages (dist/pitch/**/index.html).
// Dead = HTTP status >= 400 or timeout. For each link it reports which archived copy
// (Internet Archive, listed in src/data/references.json) and which private local copy
// (MANIFEST.json, kept outside this public repo) covers it.
// Usage: npm run build && npm run check-sources
// Local manifest: $MAIT_SOURCES_MANIFEST or ../AI-Safety-Hub-NL/bronnen/pitch/MANIFEST.json
import { readFileSync, readdirSync, statSync, existsSync } from 'node:fs';
import { join, resolve, dirname } from 'node:path';
import { createHash } from 'node:crypto';
import { fileURLToPath } from 'node:url';

const root = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const dist = join(root, 'dist', 'pitch');
const refs = JSON.parse(readFileSync(join(root, 'src/data/references.json'), 'utf8'));
const manifestPath = process.env.MAIT_SOURCES_MANIFEST ||
  resolve(root, '..', 'AI-Safety-Hub-NL/bronnen/pitch/MANIFEST.json');
const manifest = existsSync(manifestPath) ? JSON.parse(readFileSync(manifestPath, 'utf8')) : [];
const UA = 'Mozilla/5.0 (X11; Linux x86_64; rv:130.0) Gecko/20100101 Firefox/130.0';
const TIMEOUT = 25000;

function pages(dir) {
  const out = [];
  for (const f of readdirSync(dir)) {
    const p = join(dir, f);
    if (statSync(p).isDirectory()) out.push(...pages(p));
    else if (f === 'index.html') out.push(p);
  }
  return out;
}

const links = new Map(); // url -> Set(page)
for (const page of pages(dist)) {
  const html = readFileSync(page, 'utf8');
  for (const m of html.matchAll(/href="(https?:\/\/[^"]+)"/g)) {
    const u = m[1].replaceAll('&amp;', '&');
    if (!links.has(u)) links.set(u, new Set());
    links.get(u).add(page.replace(root + '/dist', ''));
  }
}

const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
async function probe(url, tries = 2) {
  let last;
  for (let attempt = 0; attempt < tries; attempt++) {
    try {
      const ctl = new AbortController();
      const t = setTimeout(() => ctl.abort(), TIMEOUT);
      const r = await fetch(url, { headers: { 'user-agent': UA, accept: '*/*' }, redirect: 'follow', signal: ctl.signal });
      const len = (await r.arrayBuffer()).byteLength;
      clearTimeout(t);
      last = { status: r.status, len };
      // Internet Archive rate-limits (429) and has short outages (5xx): back off and retry.
      if (r.status !== 429 && r.status < 500) return last;
    } catch (e) {
      last = { status: 0, len: 0, err: e.name === 'AbortError' ? 'timeout' : e.cause?.code || e.message };
    }
    if (attempt < tries - 1) await sleep(url.startsWith('https://web.archive.org/') ? 8000 : 1000);
  }
  return last;
}

const byUrl = new Map(refs.map((r) => [r.url, r]));
const rows = [];
let dead = 0, notCovered = 0;
const urls = [...links.keys()].sort();
const isArch = (u) => u.startsWith('https://web.archive.org/');
const results = await Promise.all(urls.filter((u) => !isArch(u)).map(async (u) => [u, await probe(u)]));
for (const u of urls.filter(isArch)) { results.push([u, await probe(u, 4)]); await sleep(1500); } // sequential: the Archive rate-limits
results.sort((a, b) => a[0].localeCompare(b[0]));
for (const [u, res] of results) {
  const ref = byUrl.get(u);
  const isArchive = u.startsWith('https://web.archive.org/');
  // The Internet Archive throttles clients (429, refused connections): that is not a dead link.
  const limited = isArchive && (res.status === 429 || res.err === 'ECONNREFUSED');
  const bad = !limited && (res.status === 0 || res.status >= 400);
  const challenge = !bad && res.len === 0;
  if (bad) dead++;
  let covers = '';
  if (ref) {
    const m = manifest.find((x) => x.id === ref.id);
    let local = 'no local copy';
    if (m) {
      const f = join(dirname(manifestPath), m.local);
      local = existsSync(f) && createHash('sha256').update(readFileSync(f)).digest('hex') === m.sha256
        ? `local ${m.local} (sha256 ok)` : `local ${m.local} MISSING/CHANGED`;
    }
    covers = `archive: ${ref.archive ? ref.archived : 'none'} | ${local}`;
    if (bad && !ref.archive && !m) notCovered++;
  }
  rows.push({ u, status: res.status || res.err, bad, limited, challenge, covers, isArchive, pages: [...links.get(u)] });
}

for (const r of rows) {
  const tag = r.limited ? 'LIMIT' : r.bad ? 'DEAD ' : r.challenge ? 'EMPTY' : 'ok   ';
  console.log(`${tag} ${String(r.status).padEnd(7)} ${r.u}${r.covers ? '\n        ' + r.covers : ''}`);
}
const ext = rows.filter((r) => !r.isArchive);
console.log(`\nlinks: ${rows.length} (live ${ext.length}, archive ${rows.length - ext.length}) | dead: ${dead} | archive throttled (re-run later): ${rows.filter((r) => r.limited).length} | empty-body (bot challenge?): ${rows.filter((r) => r.challenge).length} | dead and not covered by archive/local: ${notCovered}`);
const refUrls = new Set(rows.map((r) => r.u));
const missing = refs.filter((r) => !refUrls.has(r.url));
if (missing.length) console.log('references missing from built pitch:', missing.map((r) => r.id).join(', '));
process.exit(dead && notCovered ? 1 : 0);
