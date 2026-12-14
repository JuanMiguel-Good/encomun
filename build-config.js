const fs = require('node:fs');
const path = require('node:path');

function readLocalEnv() {
  const file = path.join(__dirname, '.env');
  if (!fs.existsSync(file)) return {};
  const values = {};
  for (const line of fs.readFileSync(file, 'utf8').split(/\r?\n/)) {
    const text = line.trim();
    if (!text || text.startsWith('#')) continue;
    const match = text.match(/^(?:export\s+)?([A-Za-z_][A-Za-z0-9_]*)=(.*)$/);
    if (!match) continue;
    let value = match[2].trim();
    if ((value.startsWith('"') && value.endsWith('"')) || (value.startsWith("'") && value.endsWith("'"))) {
      value = value.slice(1, -1);
    }
    values[match[1]] = value;
  }
  return values;
}

const local = readLocalEnv();
const url = process.env.VITE_SUPABASE_URL || process.env.SUPABASE_URL || local.VITE_SUPABASE_URL || local.SUPABASE_URL;
const anonKey = process.env.VITE_SUPABASE_ANON_KEY || process.env.SUPABASE_ANON_KEY || local.VITE_SUPABASE_ANON_KEY || local.SUPABASE_ANON_KEY;

if (!url || !anonKey) {
  console.error('Faltan VITE_SUPABASE_URL y VITE_SUPABASE_ANON_KEY para generar la configuración pública.');
  process.exit(1);
}

const config = {
  supabaseUrl: url,
  supabaseAnonKey: anonKey
};

fs.writeFileSync(
  path.join(__dirname, 'public-config.js'),
  `window.__ENCOMUN_CONFIG__ = ${JSON.stringify(config, null, 2)};\n`,
  'utf8'
);

const htmlPath = path.join(__dirname, 'index.html');
let html = fs.readFileSync(htmlPath, 'utf8');
const lifeB64 = fs.readFileSync(path.join(__dirname, 'public', 'Logo_ENCOMUN_life_badge.png')).toString('base64');
const lifeRx = /const LIFE_B64='[^']*';/;
if (!lifeRx.test(html)) {
  console.error('No se encontró el espacio reservado para el distintivo life.');
  process.exit(1);
}
html = html.replace(lifeRx, `const LIFE_B64='${lifeB64}';`);
const inline = `"supabaseUrl":${JSON.stringify(url)},"supabaseAnonKey":${JSON.stringify(anonKey)}`;
const rx = /<script>window\.__ENCOMUN_CONFIG__=window\.__ENCOMUN_CONFIG__\|\|\{.*?\};<\/script>/;
if (!rx.test(html)) {
  console.error('No se encontró el bloque de configuración en index.html.');
  process.exit(1);
}
html = html.replace(rx, `<script>window.__ENCOMUN_CONFIG__=window.__ENCOMUN_CONFIG__||{${inline}};</script>`);
fs.writeFileSync(htmlPath, html, 'utf8');
console.log('Configuración pública generada e incluida en index.html.');
