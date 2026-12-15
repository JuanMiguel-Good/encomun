/*
# Agregar dirección del edificio

1. Explicación general
- Añade el campo de dirección que el administrador debe completar antes de configurar espacios y propietarios.
- El onboarding y la pantalla de Configuración podrán guardar y mostrar la dirección junto con el nombre del edificio.

2. Tabla modificada
- `edificios`
- `direccion`: dirección física del edificio, obligatoria para completar el primer paso del onboarding. Se inicializa vacía para conservar los registros existentes sin perder información.

3. Seguridad
- No se modifican las políticas RLS ni los permisos existentes.
- El campo queda protegido por las mismas reglas actuales de `edificios`: solo los administradores autorizados pueden actualizarlo y los usuarios activos pueden consultar los datos permitidos.

4. Compatibilidad y datos existentes
- La operación es idempotente y no elimina ni cambia columnas existentes.
- Los edificios ya creados conservan todos sus datos; únicamente quedan con la dirección vacía hasta que el administrador la complete.
*/

ALTER TABLE public.edificios
  ADD COLUMN IF NOT EXISTS direccion text NOT NULL DEFAULT '';