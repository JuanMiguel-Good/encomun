// Acciones que solo puede hacer la administración (crear y borrar cuentas).
// Usa la clave service_role dentro del servidor; NUNCA se envía al navegador.
// v2: respuesta de diagnóstico retirada; se re-despliega para recoger secretos nuevos.
import { createClient } from 'npm:@supabase/supabase-js@2.45.0';

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Methods': 'GET, POST, PUT, DELETE, OPTIONS',
  'Access-Control-Allow-Headers': 'Content-Type, Authorization, X-Client-Info, Apikey',
};

const DOMINIO = '@encomun.app';
const slug = (s: string) => String(s).trim().toLowerCase().replace(/[^a-z0-9]+/g, '-').replace(/^-|-$/g, '');
const emailDe = (usuario: string) => slug(usuario) + DOMINIO;
const genClave = () => { const c = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789'; let s = ''; for (let i = 0; i < 6; i++) s += c[Math.floor(Math.random() * c.length)]; return s; };
const normWa = (s: string) => { let d = String(s || '').replace(/\D/g, ''); if (d.length === 9 && d[0] === '9') d = '51' + d; return d.length >= 10 && d.length <= 15 ? d : ''; };

Deno.serve(async (req: Request) => {
  if (req.method === 'OPTIONS') return new Response(null, { status: 200, headers: corsHeaders });
  const json = (body: unknown, status = 200) =>
    new Response(JSON.stringify(body), { status, headers: { ...corsHeaders, 'Content-Type': 'application/json' } });
  try {
    const url = Deno.env.get('SUPABASE_URL')!;
    const svc = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!;
    const sb = createClient(url, svc, { auth: { persistSession: false, autoRefreshToken: false } });
    const b = await req.json().catch(() => ({}));

    // Primer uso: crea el edificio y la cuenta de administración.
    if (b.accion === 'iniciar') {
      const clave = Deno.env.get('CLAVE_ADMIN_INICIAL') || 'admin123';
      if (!clave || clave.length < 8) return json({ error: 'Falta CLAVE_ADMIN_INICIAL (mínimo 8 caracteres).' }, 500);
      const { count } = await sb.from('edificios').select('id', { count: 'exact', head: true });
      if (count !== null && count > 0) return json({ ok: true, listo: true });
      const { data: ed, error: e1 } = await sb.from('edificios').insert({ nombre: Deno.env.get('NOMBRE_EDIFICIO') || 'Mi edificio' }).select().single();
      if (e1) throw e1;
      const { data: u, error: e2 } = await sb.auth.admin.createUser({ email: emailDe('admin'), password: clave, email_confirm: true });
      if (e2) throw e2;
      const { error: e3 } = await sb.from('perfiles').insert({ id: u.user.id, edificio_id: ed.id, rol: 'admin', nombre: 'Administración', temp: true });
      if (e3) throw e3;
      return json({ ok: true, listo: true });
    }

    // Las demás acciones exigen ser administrador.
    const tk = (req.headers.get('Authorization') || '').replace(/^Bearer /i, '');
    const { data: who } = await sb.auth.getUser(tk);
    if (!who || !who.user) return json({ error: 'Sesión no válida. Vuelve a ingresar.' }, 401);
    const { data: yo } = await sb.from('perfiles').select('*').eq('id', who.user.id).maybeSingle();
    if (!yo || yo.rol !== 'admin') return json({ error: 'Solo la administración puede hacer esto.' }, 403);
    const ed = yo.edificio_id;

    const crear = async (depto: string, nombre: string, wa: string) => {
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
    const perfilDe = async (depto: string) =>
      (await sb.from('perfiles').select('*').eq('edificio_id', ed).eq('depto', String(depto).toUpperCase()).eq('rol', 'propietario').maybeSingle()).data;

    if (b.accion === 'crear') {
      const r = await crear(b.depto, b.nombre, b.wa);
      return json(r.error ? { error: r.error } : { ok: true, cuenta: r }, r.error ? 400 : 200);
    }
    if (b.accion === 'crear_lote') {
      const lista = Array.isArray(b.lista) ? b.lista.slice(0, 300) : [];
      const out = [];
      for (const x of lista) out.push(await crear(x.depto, x.nombre, x.wa));
      return json({ ok: true, cuentas: out });
    }
    if (b.accion === 'reiniciar') {
      const p = await perfilDe(b.depto); if (!p) return json({ error: 'No existe ese propietario.' }, 404);
      const clave = genClave();
      const { error } = await sb.auth.admin.updateUserById(p.id, { password: clave });
      if (error) throw error;
      await sb.from('perfiles').update({ temp: true, clave_temp: clave }).eq('id', p.id);
      return json({ ok: true, clave });
    }
    if (b.accion === 'eliminar') {
      const p = await perfilDe(b.depto); if (!p) return json({ error: 'No existe ese propietario.' }, 404);
      const { error } = await sb.auth.admin.deleteUser(p.id);
      if (error) throw error;
      return json({ ok: true });
    }
    return json({ error: 'Acción desconocida.' }, 400);
  } catch (e) {
    return json({ error: (e as Error).message || 'Error del servidor.' }, 500);
  }
});