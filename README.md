# MAIT website

Dutch site for MAIT (Making AI Trustworthy), built with [Astro](https://astro.build). Static output, no client JavaScript, no external fonts, scripts, analytics or cookies.

- Text: Markdown in `src/pages/*.md` (Dutch); home page in `src/pages/index.astro`.
- Pitch (English, unchanged): `public/pitch/index.html`, served at `/mait/pitch/`.
- Base path is `/mait` (GitHub Pages). Write links in Astro files with `url()` from `src/lib/url.ts`; in Markdown use relative links (`../doe-mee/`).

```
npm install
npm run dev
npm run build && npm run check-links   # checks every internal link, asset and #fragment in dist/
```

Deploy: currently a manual build published to the `gh-pages` branch.

CI: restore `ci/deploy.yml.pending` to `.github/workflows/deploy.yml` once the token has `workflow` scope, then set Settings > Pages > Source = GitHub Actions.
