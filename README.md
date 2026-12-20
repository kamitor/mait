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

## Simulaties (Quarto + R)

De drie simulaties staan in `simulaties/` (Quarto-project, R-modellen in `simulaties/R/`, tests in `simulaties/tests/`, ontwerp in `simulaties/DESIGN.md`).
Opnieuw bouwen: `npm run simulaties` (draait eerst de R-tests, rendert met Quarto en kopieert naar `public/simulaties/`). Vereist Quarto en R (`jsonlite`).
De schuiven draaien in OJS op vooraf berekende tabellen; er worden geen externe scripts of lettertypen geladen. Gebruik in de `.qmd`-bestanden `{{< include ../_helpers.qmd >}}` en nooit een OJS-`import`: die haalt een bibliotheek van een CDN.
