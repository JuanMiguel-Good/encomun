// Acciones que solo puede hacer el servidor (crear y borrar cuentas).
// Usa la clave SUPABASE_SERVICE_ROLE_KEY, que NUNCA se envía al navegador.
const { createClient } = require('@supabase/supabase-js');

const DOMINIO = '@encomun.app';
const slug = s => String(s).trim().toLowerCase().replace(/[^a-z0-9]+/g, '-').replace(/^-|-$/g, '');
const emailDe = usuario => slug(usuario) + DOMINIO;
const genClave = () => { const c = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789'; let s = ''; for (let i = 0; i < 6; i++) s += c[Math.floor(Math.random() * c.length)]; return s; };
const normWa = s => { let d = String(s || '').replace(/\D/g, ''); if (d.length === 9 && d[0] === '9') d = '51' + d; return d.length >= 10 && d.length <= 15 ? d : ''; };

module.exports = async (req, res) => {
  res.setHeader('Cache-Control', 'no-store');
  if (req.method !== 'POST') return res.status(405).json({ error: 'Método no permitido.' });
  const url = process.env.SUPABASE_URL, svc = process.env.SUPABASE_SERVICE_ROLE_KEY;
  if (!url || !svc) return res.status(500).json({ error: 'Faltan variables de entorno en Vercel (SUPABASE_URL o SUPABASE_SERVICE_ROLE_KEY).' });
  const sb = createClient(url, svc, { auth: { persistSession: false, autoRefreshToken: false } });
  const b = typeof req.body === 'string' ? JSON.parse(req.body || '{}') : (req.body || {});
  try {
    /* --- Primer uso: crea el edificio y la cuenta de administración --- */
    if (b.accion === 'iniciar') {
      const { count } = await sb.from('edificios').select('id', { count: 'exact', head: true });
      if (count > 0) return res.status(200).json({ ok: true, listo: true });
      const clave = process.env.CLAVE_ADMIN_INICIAL;
      if (!clave || clave.length < 8) return res.status(500).json({ error: 'Falta CLAVE_ADMIN_INICIAL en Vercel (mínimo 8 caracteres).' });
      const { data: ed, error: e1 } = await sb.from('edificios').insert({ nombre: process.env.NOMBRE_EDIFICIO || 'Mi edificio' }).select().single();
      if (e1) throw e1;
      const { data: u, error: e2 } = await sb.auth.admin.createUser({ email: emailDe('admin'), password: clave, email_confirm: true });
      if (e2) throw e2;
      const { error: e3 } = await sb.from('perfiles').insert({ id: u.user.id, edificio_id: ed.id, rol: 'admin', nombre: 'Administración', temp: true });
      if (e3) throw e3;
      return res.status(200).json({ ok: true, listo: true });
    }

    /* --- Las demás acciones exigen ser administrador --- */
    const tk = (req.headers.authorization || '').replace(/^Bearer /i, '');
    const { data: who } = await sb.auth.getUser(tk);
    if (!who || !who.user) return res.status(401).json({ error: 'Sesión no válida. Vuelve a ingresar.' });
    const { data: yo } = await sb.from('perfiles').select('*').eq('id', who.user.id).single();
    if (!yo || yo.rol !== 'admin') return res.status(403).json({ error: 'Solo la administración puede hacer esto.' });
    const ed = yo.edificio_id;

    const crear = async (depto, nombre, wa) => {
      const d = String(depto).trim().toUpperCase();
      const { data: ya } = await sb.from('perfiles').select('id').eq('edificio_id', ed).eq('depto', d).maybeSingle();
      if (ya) return { depto: d, error: 'Ese departamento ya tiene acceso.' };
      const clave = genClave();
      const { data: u, error } = await sb.auth.admin.createUser({ email: emailDe(d), password: clave, email_confirm: true });
      if (error) return { depto: d, error: error.message };
      const { error: e2 } = await sb.from('perfiles').insert({ id: u.user.id, edificio_id: ed, rol: 'propietario', nombre: String(nombre).trim(), depto: d, wa: normWa(wa), temp: true, clave_temp: clave });
      if (e2) { await sb.auth.admin.deleteUser(u.user.id); return { depto: d, error: e2.message }; }
      return { depto: d, nombre: String(nombre).trim(), wa: normWa(wa), clave };
    };
    const perfilDe = async depto => (await sb.from('perfiles').select('*').eq('edificio_id', ed).eq('depto', String(depto).toUpperCase()).eq('rol', 'propietario').maybeSingle()).data;

    if (b.accion === 'crear') {
      const r = await crear(b.depto, b.nombre, b.wa);
      return res.status(r.error ? 400 : 200).json(r.error ? { error: r.error } : { ok: true, cuenta: r });
    }
    if (b.accion === 'crear_lote') {
      const lista = Array.isArray(b.lista) ? b.lista.slice(0, 300) : [];
      const out = [];
      for (const x of lista) out.push(await crear(x.depto, x.nombre, x.wa));
      return res.status(200).json({ ok: true, cuentas: out });
    }
    if (b.accion === 'reiniciar') {
      const p = await perfilDe(b.depto); if (!p) return res.status(404).json({ error: 'No existe ese propietario.' });
      const clave = genClave();
      const { error } = await sb.auth.admin.updateUserById(p.id, { password: clave });
      if (error) throw error;
      await sb.from('perfiles').update({ temp: true, clave_temp: clave }).eq('id', p.id);
      return res.status(200).json({ ok: true, clave });
    }
    if (b.accion === 'eliminar') {
      const p = await perfilDe(b.depto); if (!p) return res.status(404).json({ error: 'No existe ese propietario.' });
      const { error } = await sb.auth.admin.deleteUser(p.id);
      if (error) throw error;
      return res.status(200).json({ ok: true });
    }
    return res.status(400).json({ error: 'Acción desconocida.' });
  } catch (e) {
    return res.status(500).json({ error: e.message || 'Error del servidor.' });
  }
};
