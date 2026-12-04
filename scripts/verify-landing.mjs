import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const landingDir = path.join(root, 'keymachine-landing');
const errors = [];

function assert(condition, message) {
  if (!condition) errors.push(message);
}

// 1. Validate firebase.json
const firebasePath = path.join(root, 'firebase.json');
assert(fs.existsSync(firebasePath), 'Missing firebase.json');
if (fs.existsSync(firebasePath)) {
  const fb = JSON.parse(fs.readFileSync(firebasePath, 'utf8'));
  assert(fb.hosting && fb.hosting.public === 'keymachine-landing', 'firebase.json hosting.public must be "keymachine-landing"');
  assert(fb.hosting.cleanUrls === true, 'firebase.json hosting.cleanUrls should be true');
  assert(Array.isArray(fb.hosting.headers) && fb.hosting.headers.length >= 4, 'firebase.json should define caching and security headers');
}

// 2. Validate required files
for (const rel of ['index.html', '404.html', 'styles.css', 'app.js', 'site.webmanifest', 'robots.txt', 'sitemap.xml']) {
  assert(fs.existsSync(path.join(landingDir, rel)), `Missing keymachine-landing/${rel}`);
}

// 3. Validate HTML assets, CSP compliance, sections, and image attributes
function checkHtml(relFile, { checkSections = false } = {}) {
  const fullPath = path.join(landingDir, relFile);
  if (!fs.existsSync(fullPath)) return;
  const html = fs.readFileSync(fullPath, 'utf8');

  assert(!/<style[\s>]/i.test(html), `${relFile} contains inline <style> tag (violates strict CSP)`);
  assert(!/\sstyle\s*=/i.test(html), `${relFile} contains inline style= attribute (violates strict CSP)`);

  const scriptTags = [...html.matchAll(/<script\b([^>]*)>/gi)];
  for (const [, attrs] of scriptTags) {
    const isJsonLd = /type\s*=\s*["']application\/ld\+json["']/i.test(attrs);
    const hasSrc = /\bsrc\s*=/i.test(attrs);
    assert(isJsonLd || hasSrc, `${relFile} contains inline executable <script>`);
  }

  // Verify local src and href references
  const refs = [...html.matchAll(/\b(?:src|href)\s*=\s*["']([^"']+)["']/gi)];
  for (const [, rawRef] of refs) {
    if (
      rawRef.startsWith('http://') ||
      rawRef.startsWith('https://') ||
      rawRef.startsWith('mailto:') ||
      rawRef.startsWith('tel:') ||
      rawRef.startsWith('#')
    ) {
      continue;
    }
    const cleanRef = rawRef.split('?')[0].split('#')[0].replace(/^\//, '');
    if (!cleanRef) continue;
    assert(
      fs.existsSync(path.join(landingDir, cleanRef)),
      `${relFile} references missing local asset: ${rawRef}`,
    );
  }

  // Verify every <img> has alt, width, height to prevent CLS
  const imgTags = [...html.matchAll(/<img\b([^>]*)>/gi)];
  for (const [, attrs] of imgTags) {
    assert(/\balt\s*=/i.test(attrs), `${relFile} has <img> missing alt attribute: ${attrs.slice(0, 60)}`);
    assert(/\bwidth\s*=/i.test(attrs) && /\bheight\s*=/i.test(attrs), `${relFile} has <img> missing explicit width/height: ${attrs.slice(0, 60)}`);
  }

  if (checkSections) {
    assert(/id=["']about["']/.test(html), 'index.html missing #about section');
    assert(/id=["']features["']/.test(html), 'index.html missing #features section');
    assert(/id=["']download["']/.test(html), 'index.html missing #download section');
    assert(html.includes('https://play.google.com/store/apps/details?id=com.suriyakeys.main'), 'index.html missing Google Play download URL');
  }
}

checkHtml('index.html', { checkSections: true });
checkHtml('404.html');

// 4. Verify CSS url() references
const cssPath = path.join(landingDir, 'styles.css');
if (fs.existsSync(cssPath)) {
  const css = fs.readFileSync(cssPath, 'utf8');
  for (const [, rawUrl] of css.matchAll(/url\(["']?([^"')]+)["']?\)/gi)) {
    if (rawUrl.startsWith('data:') || rawUrl.startsWith('http')) continue;
    const cleanRef = rawUrl.split('?')[0].replace(/^\//, '');
    assert(fs.existsSync(path.join(landingDir, cleanRef)), `styles.css references missing file: ${rawUrl}`);
  }
}

// 5. Verify webmanifest JSON and icon paths
const manifestPath = path.join(landingDir, 'site.webmanifest');
if (fs.existsSync(manifestPath)) {
  const manifest = JSON.parse(fs.readFileSync(manifestPath, 'utf8'));
  for (const icon of manifest.icons ?? []) {
    const cleanRef = String(icon.src ?? '').replace(/^\//, '');
    assert(fs.existsSync(path.join(landingDir, cleanRef)), `site.webmanifest references missing icon: ${icon.src}`);
  }
}

if (errors.length) {
  console.error('Landing verification failed:\n' + errors.map(e => `  - ${e}`).join('\n'));
  process.exit(1);
}

console.log('Landing verification passed: firebase.json, HTML, CSP hygiene, assets, and SEO files verified.');
