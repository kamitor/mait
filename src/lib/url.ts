// Join a site-relative path to the configured base ("/mait").
// Astro does not add the base to hrefs we write ourselves, so every link uses this.
export function url(path = ''): string {
  const base = import.meta.env.BASE_URL.replace(/\/+$/, '');
  const clean = path.replace(/^\/+/, '');
  return `${base}/${clean}`;
}
