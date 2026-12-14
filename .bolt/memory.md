# Project memory

## Product intent & audience

- App "EnComún": gestión de espacios comunes de un edificio (reservas de piscina, parrilla, etc.), administración de propietarios y comprobantes de pago.
- Audiencia: administrador de edificio sin conocimientos técnicos; quiere que todo funcione dentro de Bolt (sin GitHub ni Vercel), y configurar el resto manualmente desde la app (datos del edificio, Yape, plazos, propietarios con claves de acceso vía WhatsApp).

## Brand personality & voice

- Comunicación en español, tono cercano y honesto, explicaciones sin jerga técnica (ej. "pieza de servidor", "base de datos conectada de Bolt").

## Visual design & UX direction

- Flujo clave: módulos Configuración, Espacios, Propietarios, "Mi cuenta" (cambio de contraseña admin); reservas con lista de pendientes para administración.
- Propietarios ingresan solo con departamento + "clave de acceso" (6 caracteres, permanente); no existe pantalla de creación/cambio de contraseña para ellos. Admin mantiene usuario + contraseña fuerte.
- Preferencia del usuario: pantallas con pocos botones; una sola acción principal y como máximo una secundaria.
- Si la conexión con Supabase falla, mostrar un mensaje claro en pantalla, nunca quedarse en blanco.

## Decisions, constraints & rationale

- Todo corre dentro de Bolt; se descartó Vercel/GitHub. App conectada directamente a Supabase (URL + clave pública anónima), sin servidor intermediario.
- Esquema SQL ejecutado como migración: edificio, espacios, reservas (bloqueo de horarios cruzados), cuentas y storage privado para comprobantes. RLS corregido: rol público sin acceso sin cuenta.
- Administración de propietarios (crear/eliminar en lote, claves, reset) vive en Edge Function `admin` en Supabase; claves/secreto solo en el servidor, nunca en el navegador. No registrar credenciales en memoria.
- Edge Function `admin` quedó verificada como desplegada (no había versión pendiente al final).
- Flujo de claves simplificado (aplicado): la clave temporal pasó a ser "clave de acceso" permanente; se eliminó la pantalla "Crea tu contraseña" con su checklist, generador y validaciones. Restablecer clave en Propietarios genera una nueva e invalida la anterior; el mensaje de WhatsApp ya lo explica. No hizo falta tocar base de datos ni Edge Function.
- Existe una credencial de admin por defecto de fábrica; el usuario debe cambiarla desde "Mi cuenta". No almacenar el valor en memoria.
- Primer arranque: robustecido; edificio "Mi edificio" y espacio de prueba "Piscina" ya existen y pueden eliminarse.
- Mantener conexión Supabase existente; no recrear base de datos ni tocar reservas.

## Open questions & assumptions

- Pendiente: verificar en vista previa ingreso de propietario con clave de acceso y de admin con su contraseña; probar restablecer clave y que la anterior deje de servir.
- Pendiente: probar ciclo completo con datos reales (espacios, propietarios de prueba, reserva, aparición en pendientes).
- Pendiente: usuario cambiará la credencial de admin por defecto desde "Mi cuenta" y definirá datos reales del edificio, cuentas Yape, plazos y propietarios dentro de la app.
- Supuesto: la base de datos conectada de Bolt quedó correctamente inicializada por la migración.