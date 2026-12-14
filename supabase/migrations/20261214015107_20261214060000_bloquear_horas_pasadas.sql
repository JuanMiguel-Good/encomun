/*
# Bloquear horas ya pasadas del día de hoy en reservas de propietarios

1. Qué cambia
- La función `crear_reserva` (la que usan los propietarios al reservar desde la app)
  ahora también valida la HORA, no solo la fecha.
- Nueva regla: si la reserva es para HOY, la hora de inicio debe ser posterior a la
  hora actual (hora de Lima). La franja que ya empezó ("en curso") y las que ya
  pasaron quedan bloqueadas.
- Antes solo se validaba que la fecha no fuera anterior a hoy, así que un
  propietario podía reservar una franja de hoy que ya había comenzado o pasado.

2. Qué NO cambia
- `reservar_para` y `crear_bloqueo` (acciones de la administración) siguen igual:
  la administración puede registrar reservas o bloqueos en horarios pasados para
  correcciones, según decisión del usuario.
- No se tocan tablas, columnas, políticas RLS ni permisos (GRANT) existentes.
  CREATE OR REPLACE FUNCTION conserva los permisos ya otorgados.

3. Detalles
- Se usa `hoy_lima()` y la zona horaria 'America/Lima' para que el corte sea
  correcto aunque el servidor esté en otra zona horaria.
- El mensaje de error nuevo es 'hora_pasada'; la app ya lo traduce a
  "Esa hora ya pasó. Elige otra.".
- La migración es idempotente (CREATE OR REPLACE puede re-ejecutarse).
*/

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
  if p_fecha = hoy_lima() and p_hora_ini <= extract(hour from (now() at time zone 'America/Lima'))::int then raise exception 'hora_pasada'; end if;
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
