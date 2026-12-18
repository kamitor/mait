import { defineConfig } from 'astro/config';

// GitHub Pages: https://kamitor.github.io/mait/
export default defineConfig({
  site: 'https://kamitor.github.io',
  base: '/mait',
  trailingSlash: 'always',
  build: { format: 'directory' },
  devToolbar: { enabled: false },
});
