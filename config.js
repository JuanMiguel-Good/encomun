// Entrega al navegador los datos públicos de Supabase y el nombre del edificio.
const { createClient } = require('@supabase/supabase-js');
module.exports = async (req, res) => {
  res.setHeader('Cache-Control', 'no-store');
  const url = process.env.SUPABASE_URL, key = process.env.SUPABASE_ANON_KEY, svc = process.env.SUPABASE_SERVICE_ROLE_KEY;
  if (!url || !key) return res.status(500).json({ error: 'Faltan SUPABASE_URL o SUPABASE_ANON_KEY en Vercel.' });
  let nombre = '';
  try {
    if (svc) {
      const sb = createClient(url, svc, { auth: { persistSession: false } });
      const { data } = await sb.from('edificios').select('nombre').limit(1).maybeSingle();
      nombre = (data && data.nombre) || '';
    }
  } catch (_) {}
  res.status(200).json({ url, key, nombre });
};
