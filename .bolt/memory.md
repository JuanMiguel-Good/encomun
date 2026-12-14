# Project memory

## Product intent & audience

- App "EnComún": gestión de espacios comunes de un edificio (reservas de piscina, parrilla, etc.), administración de propietarios y comprobantes de pago.
- Audiencia: administrador de edificio sin conocimientos técnicos; quiere que todo funcione dentro de Bolt (sin GitHub ni Vercel), y configurar el resto manualmente desde la app (datos del edificio, Yape, plazos, propietarios con claves temporales vía WhatsApp).

## Brand personality & voice

- Comunicación en español, tono cercano y honesto, explicaciones sin jerga técnica (ej. "pieza de servidor", "base de datos conectada de Bolt").

## Visual design & UX direction

- Sin indicaciones visuales explícitas aún.
- Flujo clave: primer ingreso crea automáticamente edificio + cuenta admin; módulos Configuración, Espacios, Propietarios, "Mi cuenta" (cambio de contraseña); reservas con lista de pendientes para administración.

## Decisions, constraints & rationale

- Todo corre dentro de Bolt usando la base de datos conectada; se descartó Vercel/GitHub. App conectada directamente a Supabase (URL + clave pública anónima), sin servidor intermediario.
- Esquema SQL ya ejecutado como migración: edificio, espacios, reservas (con bloqueo de horarios cruzados), cuentas y storage privado para comprobantes. Permisos corregidos para que el rol público no tenga acceso sin cuenta.
- Pieza de administración (crear/eliminar propietarios en lote, claves temporales, reset) migrada a Edge Function en Supabase; claves/secreto guardados en el servidor, nunca visibles en el navegador. No registrar credenciales en memoria.
- La contraseña inicial de administración sugerida por el usuario fue rechazada por el servicio de auth (demasiado común) y se reemplazó por una temporal; usuario debe cambiarla en "Mi cuenta".
- Función Edge `admin` tiene una versión pendiente de re-desplegar (ajuste de robustez del primer arranque + propagación del secreto), bloqueada por límite de despliegues de la sesión. Las acciones de propietarios ya funcionan con la versión desplegada (usan la sesión del admin). Completar pidiendo "despliega las funciones pendientes" o publicando el proyecto.
- El primer arranque automático ya no falla si todo está creado (la app lo ignora silenciosamente); edificio "Mi edificio" y espacio de prueba "Piscina" ya existen y pueden eliminarse.

## Open questions & assumptions

- Pendiente: re-desplegar la función `admin` cuando se restablezca el límite de despliegues.
- Pendiente: probar ciclo completo con datos reales (crear espacios reales, propietarios de prueba, reserva, aparición en pendientes de administración).
- Pendiente: usuario definirá datos reales del edificio, cuentas Yape, plazos y lista de propietarios dentro de la app.
- Supuesto: la base de datos conectada de Bolt quedó correctamente inicializada por la migración.