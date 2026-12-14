/*
# Cancelación del propietario: solo solicitudes sin comprobante

1. Qué cambia
- `cancelar_reserva(uuid)`: para propietarios (no administración), la cancelación ahora
  exige que la reserva esté 'pendiente' y sin comprobante subido (comprobante_path nulo),
  sin importar las horas que falten para el inicio. Antes exigía un plazo mínimo de
  horas (cancel_h del edificio) y permitía cancelar pendientes y aprobadas.
- La administración sigue pudiendo cancelar cualquier reserva pendiente o aprobada,
  sin plazo ni restricción de comprobante (igual que antes).
- El error 'fuera_de_plazo' ya no se usa aquí; los nuevos rechazos devuelven
  'sin_permiso' / 'estado_invalido' según el caso.

2. Seguridad
- Sin cambios de RLS, políticas ni grants: misma función, mismos permisos.

3. Notas
- El campo cancel_h del edificio queda intacto (no se borra nada); solo deja de
  usarse para esta regla.
- Idempotente: recrea la función con create or replace.
*/

create or replace function cancelar_reserva(p_reserva uuid)
returns void language plpgsql security definer set search_path = public as $$
declare r reservas;
begin
  select * into r from reservas where id = p_reserva and edificio_id = mi_edificio();
  if not found then raise exception 'no_existe'; end if;
  if r.estado not in ('pendiente','aprobada') then raise exception 'estado_invalido'; end if;
  if not soy_admin() then
    if r.perfil_id is distinct from auth.uid() or not soy_activo() then raise exception 'sin_permiso'; end if;
    if r.estado <> 'pendiente' or r.comprobante_path is not null then raise exception 'sin_permiso'; end if;
  end if;
  update reservas set estado = 'cancelada' where id = p_reserva;
end $$;
