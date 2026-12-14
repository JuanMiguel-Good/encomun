/*
# Endurecer permisos: quitar acceso del rol público (anon)

1. Explicación general
- La migración inicial otorgó por defecto todos los permisos al rol `anon`
  (visitantes sin cuenta). Las políticas solo permiten `authenticated`, pero
  los GRANT amplios no deben quedar: se retiran para respetar el mínimo.
- `service_role` conserva lo que la función de administración necesita.

2. Seguridad
- REVOKE ALL en las 4 tablas para anon.
- No cambia políticas ni datos.
*/

revoke all on edificios from anon;
revoke all on perfiles from anon;
revoke all on espacios from anon;
revoke all on reservas from anon;