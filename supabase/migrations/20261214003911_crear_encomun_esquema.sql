/*
# Crear esquema EnComún (edificio, perfiles, espacios, reservas, comprobantes)

1. Explicación general
- Crea la base de datos completa de la app EnComún: gestión de espacios comunes
  de un edificio con reservas, bloqueos y comprobantes de pago privados.
- Idempotente: puede ejecutarse más de una vez sin romper nada.

2. Tipos y extensiones
- extiende `btree_gist` (necesario para impedir horarios cruzados).
- Tipo enumerado `rol_usuario` ('admin','propietario').
- Tipo enumerado `estado_reserva` ('pendiente','aprobada','rechazada','cancelada').

3. Nuevas tablas
- `edificios`: datos del edificio (nombre, contacto, Yape, plazos, lista de deptos).
- `perfiles`: cuenta de cada usuario (admin o propietario), ligada a auth.users.
- `espacios`: áreas comunes (piscina, parrilla...) con horarios y tarifas.
- `reservas`: reservas y bloqueos, con restricción que impide horarios cruzados.

4. Funciones (todas SECURITY DEFINER, permisos verificados dentro)
- ayudas: hoy_lima(), mi_edificio(), soy_admin(), soy_activo()
- liberar_vencidas(): cancela reservas pendientes cuyo comprobante venció
- ocupacion(desde, hasta): horarios ocupados sin datos personales de otros
- crear_reserva, adjuntar_comprobante, cancelar_reserva
- aprobar_reserva, rechazar_reserva, crear_bloqueo, quitar_bloqueo
- reservar_para (admin registra a nombre de un propietario)
- actualizar_mi_perfil, clave_cambiada

5. Seguridad
- RLS activado en las 4 tablas; políticas por fila (solo tu edificio).
- Storage: bucket privado 'comprobantes' con políticas subir/ver.
- Grants: tablas a authenticated; funciones RPC solo a authenticated.
*/

create extension if not exists btree_gist;

do $$ begin create type rol_usuario as enum ('admin','propietario'); exception when duplicate_object then null; end $$;
do $$ begin create type estado_reserva as enum ('pendiente','aprobada','rechazada','cancelada'); exception when duplicate_object then null; end $$;

create table if not exists edificios (
  id              uuid primary key default gen_random_uuid(),
  nombre          text not null default 'Mi edificio',
  contacto        text default '',
  yape            text default '',
  titular         text default '',
  banco           text default '',
  cuenta          text default '',
  antic           int not null default 30 check (antic between 1 and 365),
  cancel_h        int not null default 12 check (cancel_h between 0 and 720),
  max_act         int not null default 3  check (max_act between 1 and 50),
  reten_h         int not null default 2  check (reten_h between 1 and 72),
  deptos          text[] not null default '{}',
  creado_en       timestamptz not null default now()
);

create table if not exists perfiles (
  id          uuid primary key references auth.users(id) on delete cascade,
  edificio_id uuid not null references edificios(id) on delete cascade,
  rol         rol_usuario not null default 'propietario',
  nombre      text not null,
  depto       text,
  wa          text default '',
  temp        boolean not null default false,
  clave_temp  text,
  off         boolean not null default false,
  creado_en   timestamptz not null default now(),
  unique (edificio_id, depto)
);

create table if not exists espacios (
  id          uuid primary key default gen_random_uuid(),
  edificio_id uuid not null references edificios(id) on delete cascade,
  tipo        text not null default 'otro',
  nombre      text not null,
  desde       int not null default 8  check (desde between 0 and 23),
  hasta       int not null default 20 check (hasta between 1 and 24),
  modo        text not null default 'bloque' check (modo in ('bloque','hora')),
  dur         int not null default 2 check (dur between 1 and 24),
  max_h       int not null default 2 check (max_h between 1 and 24),
  tarifa      numeric(10,2) not null default 0 check (tarifa >= 0),
  aforo       int not null default 0,
  ind         jsonb not null default '[]',
  creado_en   timestamptz not null default now(),
  check (hasta > desde)
);

create table if not exists reservas (
  id               uuid primary key default gen_random_uuid(),
  ediicio_id       uuid,
  edificio_id      uuid not null references edificios(id) on delete cascade,
  espacio_id       uuid not null references espacios(id) on delete cascade,
  tipo             text not null default 'reserva' check (tipo in ('reserva','bloqueo')),
  perfil_id        uuid references perfiles(id) on delete set null,
  depto            text,
  nombre           text,
  fecha            date not null,
  hora_ini         int not null check (hora_ini between 0 and 23),
  duracion         int not null check (duracion between 1 and 24),
  total            numeric(10,2) not null default 0,
  estado           estado_reserva not null default 'pendiente',
  comprobante_path text,
  comprobante_tipo text,
  vence_en         timestamptz,
  motivo           text,
  origen           text,
  creado_en        timestamptz not null default now(),
  check (hora_ini + duracion <= 24),
  constraint sin_cruces exclude using gist (
    espacio_id with =, fecha with =, int4range(hora_ini, hora_ini + duracion) with &&
  ) where (estado in ('pendiente','aprobada'))
);
create index if not exists reservas_fecha on reservas (edificio_id, fecha);
create index if not exists reservas_perfil on reservas (perfil_id);

-- ---------- Ayudas ----------
create or replace function hoy_lima() returns date language sql stable as
$$ select (now() at time zone 'America/Lima')::date $$;

create or replace function mi_edificio() returns uuid language sql stable security definer set search_path = public as
$$ select edificio_id from perfiles where id = auth.uid() $$;

create or replace function soy_admin() returns boolean language sql stable security definer set search_path = public as
$$ select coalesce((select rol = 'admin' from perfiles where id = auth.uid()), false) $$;

create or replace function soy_activo() returns boolean language sql stable security definer set search_path = public as
$$ select coalesce((select not off from perfiles where id = auth.uid()), false) $$;

-- ---------- Permisos por fila ----------
alter table edificios enable row level security;
alter table perfiles  enable row level security;
alter table espacios  enable row level security;
alter table reservas  enable row level security;

drop policy if exists edificios_ver on edificios;
create policy edificios_ver on edificios for select to authenticated using (id = mi_edificio());
drop policy if exists edificios_editar on edificios;
create policy edificios_editar on edificios for update to authenticated
  using (id = mi_edificio() and soy_admin()) with check (id = mi_edificio() and soy_admin());

drop policy if exists perfiles_ver on perfiles;
create policy perfiles_ver on perfiles for select to authenticated
  using (id = auth.uid() or (edificio_id = mi_edificio() and soy_admin()));
drop policy if exists perfiles_editar on perfiles;
create policy perfiles_editar on perfiles for update to authenticated
  using (edificio_id = mi_edificio() and soy_admin() and rol = 'propietario')
  with check (edificio_id = mi_edificio() and soy_admin() and rol = 'propietario');

drop policy if exists espacios_ver on espacios;
create policy espacios_ver on espacios for select to authenticated using (edificio_id = mi_edificio() and soy_activo());
drop policy if exists espacios_admin on espacios;
create policy espacios_admin on espacios for all to authenticated
  using (edificio_id = mi_edificio() and soy_admin()) with check (edificio_id = mi_edificio() and soy_admin());

drop policy if exists reservas_ver on reservas;
create policy reservas_ver on reservas for select to authenticated
  using (edificio_id = mi_edificio() and soy_activo() and (soy_admin() or perfil_id = auth.uid()));

-- ---------- Funciones ----------
create or replace function liberar_vencidas() returns int language plpgsql security definer set search_path = public as $$
declare n int;
begin
  update reservas set estado = 'cancelada', motivo = 'venció'
   where estado = 'pendiente' and tipo = 'reserva' and total > 0 and comprobante_path is null
     and vence_en is not null and vence_en < now();
  get diagnostics n = row_count; return n;
end $$;

create or replace function ocupacion(p_desde date, p_hasta date)
returns table (espacio_id uuid, fecha date, hora_ini int, duracion int, estado estado_reserva, tipo text, motivo text, mia boolean)
language plpgsql security definer set search_path = public as $$
begin
  if not soy_activo() then return; end if;
  perform liberar_vencidas();
  return query
    select r.espacio_id, r.fecha, r.hora_ini, r.duracion, r.estado, r.tipo,
           case when r.tipo = 'bloqueo' then r.motivo end, (r.perfil_id = auth.uid())
      from reservas r
     where r.edificio_id = mi_edificio() and r.fecha between p_desde and p_hasta
       and r.estado in ('pendiente','aprobada');
end $$;

create or replace function crear_reserva(p_espacio uuid, p_fecha date, p_hora_ini int, p_duracion int)
returns uuid language plpgsql security definer set search_path = public as $$
declare p perfiles; e edificios; s espacios; tot numeric; nuevo uuid; activas int;
begin
  select * into p from perfiles where id = auth.uid();
  if not found or p.off or p.rol <> 'propietario' then raise exception 'sin_permiso'; end if;
  select * into e from edificios where id = p.edificio_id;
  select * into s from espacios where id = p_espacio and edificio_id = p.edificio_id;
  if not found then raise exception 'espacio_no_existe'; end if;
  perform liberar_vencidas();
  if p_fecha < hoy_lima() then raise exception 'fecha_pasada'; end if;
  if p_fecha > hoy_lima() + e.antic then raise exception 'muy_adelantada'; end if;
  if p_hora_ini < s.desde or p_hora_ini + p_duracion > s.hasta then raise exception 'fuera_de_horario'; end if;
  if s.modo = 'bloque' and (p_duracion <> s.dur or (p_hora_ini - s.desde) % s.dur <> 0) then raise exception 'bloque_invalido'; end if;
  if s.modo = 'hora' and p_duracion > s.max_h then raise exception 'muchas_horas'; end if;
  select count(*) into activas from reservas
   where perfil_id = p.id and tipo = 'reserva' and estado in ('pendiente','aprobada') and fecha >= hoy_lima();
  if activas >= e.max_act then raise exception 'maximo_activas'; end if;
  tot := case when s.modo = 'hora' then s.tarifa * p_duracion else s.tarifa end;
  begin
    insert into reservas(edificio_id, espacio_id, perfil_id, depto, nombre, fecha, hora_ini, duracion, total, estado, vence_en)
    values (p.edificio_id, s.id, p.id, p.depto, p.nombre, p_fecha, p_hora_ini, p_duracion, tot, 'pendiente',
            case when tot > 0 then now() + make_interval(hours => e.reten_h) end)
    returning id into nuevo;
  exception when exclusion_violation then raise exception 'horario_ocupado'; end;
  return nuevo;
end $$;

create or replace function adjuntar_comprobante(p_reserva uuid, p_path text, p_tipo text)
returns void language plpgsql security definer set search_path = public as $$
declare r reservas;
begin
  select * into r from reservas where id = p_reserva and perfil_id = auth.uid();
  if not found then raise exception 'sin_permiso'; end if;
  if r.estado <> 'pendiente' then raise exception 'estado_invalido'; end if;
  if split_part(p_path, '/', 1) <> r.edificio_id::text or split_part(p_path, '/', 2) <> r.id::text then raise exception 'ruta_invalida'; end if;
  update reservas set comprobante_path = p_path, comprobante_tipo = p_tipo, vence_en = null where id = p_reserva;
end $$;

create or replace function cancelar_reserva(p_reserva uuid)
returns void language plpgsql security definer set search_path = public as $$
declare r reservas; e edificios;
begin
  select * into r from reservas where id = p_reserva and edificio_id = mi_edificio();
  if not found then raise exception 'no_existe'; end if;
  if r.estado not in ('pendiente','aprobada') then raise exception 'estado_invalido'; end if;
  if not soy_admin() then
    if r.perfil_id is distinct from auth.uid() or not soy_activo() then raise exception 'sin_permiso'; end if;
    select * into e from edificios where id = r.edificio_id;
    if (r.fecha::timestamp + make_interval(hours => r.hora_ini)) at time zone 'America/Lima' - now() < make_interval(hours => e.cancel_h) then
      raise exception 'fuera_de_plazo';
    end if;
  end if;
  update reservas set estado = 'cancelada' where id = p_reserva;
end $$;

create or replace function aprobar_reserva(p_reserva uuid)
returns void language plpgsql security definer set search_path = public as $$
declare r reservas;
begin
  if not soy_admin() then raise exception 'sin_permiso'; end if;
  select * into r from reservas where id = p_reserva and edificio_id = mi_edificio() and tipo = 'reserva';
  if not found then raise exception 'no_existe'; end if;
  if r.estado <> 'pendiente' then raise exception 'estado_invalido'; end if;
  if r.total > 0 and r.comprobante_path is null then raise exception 'falta_comprobante'; end if;
  update reservas set estado = 'aprobada', vence_en = null where id = p_reserva;
end $$;

create or replace function rechazar_reserva(p_reserva uuid, p_motivo text default null)
returns void language plpgsql security definer set search_path = public as $$
begin
  if not soy_admin() then raise exception 'sin_permiso'; end if;
  update reservas set estado = 'rechazada', motivo = p_motivo, vence_en = null
   where id = p_reserva and edificio_id = mi_edificio() and tipo = 'reserva' and estado = 'pendiente';
  if not found then raise exception 'no_existe'; end if;
end $$;

create or replace function crear_bloqueo(p_espacio uuid, p_fecha date, p_hora_ini int, p_duracion int, p_motivo text)
returns uuid language plpgsql security definer set search_path = public as $$
declare nuevo uuid;
begin
  if not soy_admin() then raise exception 'sin_permiso'; end if;
  if not exists (select 1 from espacios where id = p_espacio and edificio_id = mi_edificio()) then raise exception 'espacio_no_existe'; end if;
  begin
    insert into reservas(edificio_id, espacio_id, tipo, fecha, hora_ini, duracion, total, estado, motivo)
    values (mi_edificio(), p_espacio, 'bloqueo', p_fecha, p_hora_ini, p_duracion, 0, 'aprobada', coalesce(nullif(trim(p_motivo),''),'Sin motivo'))
    returning id into nuevo;
  exception when exclusion_violation then raise exception 'horario_ocupado'; end;
  return nuevo;
end $$;

create or replace function quitar_bloqueo(p_id uuid)
returns void language plpgsql security definer set search_path = public as $$
begin
  if not soy_admin() then raise exception 'sin_permiso'; end if;
  update reservas set estado = 'cancelada' where id = p_id and tipo = 'bloqueo' and edificio_id = mi_edificio();
end $$;

create or replace function reservar_para(p_espacio uuid, p_depto text, p_nombre text, p_fecha date, p_hora_ini int, p_duracion int)
returns uuid language plpgsql security definer set search_path = public as $$
declare s espacios; nuevo uuid; pid uuid;
begin
  if not soy_admin() then raise exception 'sin_permiso'; end if;
  select * into s from espacios where id = p_espacio and edificio_id = mi_edificio();
  if not found then raise exception 'espacio_no_existe'; end if;
  select id into pid from perfiles where edificio_id = mi_edificio() and depto = p_depto;
  begin
    insert into reservas(edificio_id, espacio_id, perfil_id, depto, nombre, fecha, hora_ini, duracion, total, estado, origen)
    values (mi_edificio(), s.id, pid, p_depto, p_nombre, p_fecha, p_hora_ini, p_duracion,
            case when s.modo = 'hora' then s.tarifa * p_duracion else s.tarifa end, 'aprobada', 'admin')
    returning id into nuevo;
  exception when exclusion_violation then raise exception 'horario_ocupado'; end;
  return nuevo;
end $$;

create or replace function actualizar_mi_perfil(p_nombre text, p_wa text)
returns void language plpgsql security definer set search_path = public as $$
begin
  update perfiles set nombre = coalesce(nullif(trim(p_nombre),''), nombre), wa = coalesce(p_wa, wa) where id = auth.uid();
end $$;

create or replace function clave_cambiada()
returns void language sql security definer set search_path = public as
$$ update perfiles set temp = false, clave_temp = null where id = auth.uid() $$;

-- ---------- Comprobantes (archivos privados) ----------
insert into storage.buckets (id, name, public) values ('comprobantes','comprobantes', false) on conflict (id) do nothing;

drop policy if exists comp_subir on storage.objects;
create policy comp_subir on storage.objects for insert to authenticated
  with check (bucket_id = 'comprobantes' and (storage.foldername(name))[1] = mi_edificio()::text
              and exists (select 1 from reservas r where r.id::text = (storage.foldername(name))[2] and r.perfil_id = auth.uid()));
drop policy if exists comp_ver on storage.objects;
create policy comp_ver on storage.objects for select to authenticated
  using (bucket_id = 'comprobantes' and (storage.foldername(name))[1] = mi_edificio()::text
         and (soy_admin() or exists (select 1 from reservas r where r.id::text = (storage.foldername(name))[2] and r.perfil_id = auth.uid())));

-- ---------- Quién puede llamar qué ----------
revoke execute on all functions in schema public from public, anon;
grant execute on function hoy_lima(), mi_edificio(), soy_admin(), soy_activo(), liberar_vencidas(),
  ocupacion(date,date), crear_reserva(uuid,date,int,int), adjuntar_comprobante(uuid,text,text),
  cancelar_reserva(uuid), aprobar_reserva(uuid), rechazar_reserva(uuid,text),
  crear_bloqueo(uuid,date,int,int,text), quitar_bloqueo(uuid),
  reservar_para(uuid,text,text,date,int,int), actualizar_mi_perfil(text,text), clave_cambiada()
to authenticated;

grant select, insert, update, delete on all tables in schema public to service_role;
grant usage on all sequences in schema public to service_role;