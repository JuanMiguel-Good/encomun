# Project memory

## Product intent & audience

- App "EnComún": gestión de espacios comunes de un edificio (reservas de piscina, parrilla, etc.), administración de propietarios y comprobantes de pago.
- Audiencia: administrador de edificio sin conocimientos técnicos; quiere que todo funcione dentro de Bolt (sin GitHub ni Vercel), y configurar el resto manualmente desde la app (datos del edificio, Yape, plazos, propietarios con claves temporales vía WhatsApp).

## Brand personality & voice

- Comunicación en español, tono cercano y honesto, explicaciones sin jerga técnica (ej. "pieza de servidor", "base de datos conectada de Bolt").

## Visual design & UX direction

- No hay indicaciones visuales explícitas aún.
- Flujo clave: primer ingreso crea automáticamente edificio + cuenta admin; módulos Configuración, Espacios, Propietarios, "Mi cuenta" (cambio de contraseña); reservas con lista de pendientes para administración.

## Decisions, constraints & rationale

- Todo corre dentro de Bolt usando la base de datos conectada; se descartó Vercel/GitHub.
- Se ejecutará `base-de-datos.sql` al pasar a modo construcción (Bolt no permite ejecutarlo en modo planificación): crea edificio, espacios, reservas, cuentas y storage privado para comprobantes.
- La pieza de administración (crear/eliminar propietarios en lote, claves temporales, reset) se migrará de función Vercel a una función segura (Edge Function) en Supabase, con la misma lógica.
- App conectada directamente a Supabase (URL + clave pública anónima) en lugar de un servidor intermediario.
- Autenticación admin: credenciales iniciales provistas por el usuario; almacenar la contraseña de administración como secreto de servidor (nunca visible en la app). No registrar la contraseña en memoria.
- Recomendado al usuario cambiar la contraseña inicial tras las pruebas por ser corta y predecible.

## Open questions & assumptions

- Supuesto: la base de datos conectada de Bolt es la requerida y está vacía hasta ejecutar el SQL en modo construcción.
- Pendiente: verificación de permisos/RLS tras crear el esquema.
- Pendiente: probar ciclo completo (crear espacio, propietario de prueba, reserva, aparición en pendientes de administración) tras el build.
- Pendiente: el usuario definirá datos reales del edificio, cuentas Yape, plazos y lista de propietarios dentro de la app.