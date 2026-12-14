# Project memory

## Product intent & audience

- App "EnComún": gestión de espacios comunes de un edificio (reservas de piscina, parrilla, etc.), administración de propietarios y comprobantes de pago.
- Audiencia: administrador de edificio sin conocimientos técnicos; quiere que todo funcione dentro de Bolt (sin GitHub ni Vercel), y configurar el resto manualmente desde la app (datos del edificio, Yape, plazos, propietarios con claves de acceso vía WhatsApp).

## Brand personality & voice

- Comunicación en español, tono cercano y honesto, explicaciones sin jerga técnica (ej. "pieza de servidor", "base de datos conectada de Bolt"); resúmenes finales con qué cambió y sugerencia de prueba en vista previa.

## Visual design & UX direction

- Flujo clave: módulos Configuración, Espacios, Propietarios, "Mi cuenta" (cambio de contraseña admin); reservas con lista de pendientes para administración.
- Propietarios ingresan solo con departamento + "clave de acceso" (6 caracteres, permanente); sin pantalla de creación/cambio de contraseña para ellos. Admin mantiene usuario + contraseña fuerte.
- Preferencia del usuario: pantallas con pocos botones; una sola acción principal y como máximo una secundaria.
- Si la conexión con Supabase falla, mostrar un mensaje claro en pantalla, nunca quedarse en blanco.
- Parrilla de horarios: franjas pasadas del día se muestran como "Ya pasó" (estilo gris de no disponible) y no son seleccionables para propietarios.
- Ficha de espacio comunica la regla de duración al propietario en lenguaje simple (ej. "reservas de X h, en la hora que elijas").

## Decisions, constraints & rationale

- Todo corre dentro de Bolt; se descartó Vercel/GitHub. App conectada directamente a Supabase (URL + clave pública anónima), sin servidor intermediario.
- Esquema SQL ejecutado como migración: edificio, espacios, reservas (bloqueo de horarios cruzados), cuentas y storage privado para comprobantes. RLS corregido: rol público sin acceso sin cuenta.
- Administración de propietarios (crear/eliminar en lote, claves, reset) vive en Edge Function `admin` en Supabase; claves/secreto solo en el servidor, nunca en el navegador. No registrar credenciales en memoria.
- Edge Function `admin` verificada como desplegada.
- Clave de acceso permanente (se eliminó la clave temporal y la pantalla "Crea tu contraseña"); restablecer clave en Propietarios genera una nueva e invalida la anterior; el mensaje de WhatsApp ya lo explica.
- Credencial de admin por defecto de fábrica; el usuario debe cambiarla desde "Mi cuenta". No almacenar el valor en memoria.
- Primer arranque robustecido: edificio "Mi edificio" y espacio de prueba "Piscina" existen y pueden eliminarse.
- Reglas de reserva aplicadas (app + base de datos, para que valgan de fondo):
  - Propietarios no pueden seleccionar ni enviar reservas en franjas pasadas o ya iniciadas del día actual (doble verificación: parrilla y al enviar, con aviso "Esa hora ya pasó. Elige otra.").
  - Modo "Por hora": duración fija = máximo de horas configurado por el administrador en la ficha del espacio (ya no la elige el propietario); inicio libre en hora exacta.
  - Administración conserva flexibilidad: puede registrar reservas/bloqueos en horarios pasados para correcciones.
- Mantener conexión Supabase existente; no recrear base de datos ni tocar reservas.

## Open questions & assumptions

- Pendiente: verificar en vista previa ingreso de propietario con clave de acceso y de admin con su contraseña; probar restablecer clave y que la anterior deje de servir.
- Pendiente: probar ciclo completo con datos reales (espacios, propietarios de prueba, reserva, aparición en pendientes).
- Pendiente: probar nuevas reglas: franjas "Ya pasó" no seleccionables hoy, aviso al enviar hora vencida, y duración fija en un espacio "Por hora" (ej. 2 h).
- Pendiente: usuario cambiará la credencial de admin por defecto desde "Mi cuenta" y definirá datos reales del edificio, cuentas Yape, plazos y propietarios dentro de la app.
- Supuesto: la base de datos conectada de Bolt quedó correctamente inicializada por la migración.