# Project memory

## Product intent & audience

- App "EnComún": gestión de espacios comunes de un edificio (reservas de piscina, parrilla, etc.), administración de propietarios y comprobantes de pago.
- Audiencia: administrador de edificio sin conocimientos técnicos; quiere que todo funcione dentro de Bolt (sin GitHub ni Vercel), y configurar el resto manualmente desde la app (datos del edificio, Yape, plazos, propietarios con claves temporales vía WhatsApp).

## Brand personality & voice

- Comunicación en español, tono cercano y honesto, explicaciones sin jerga técnica (ej. "pieza de servidor", "base de datos conectada de Bolt").

## Visual design & UX direction

- Flujo clave: primer ingreso crea automáticamente edificio + cuenta admin; módulos Configuración, Espacios, Propietarios, "Mi cuenta" (cambio de contraseña); reservas con lista de pendientes para administración.
- Si la conexión con Supabase falla, la app debe mostrar un mensaje claro en pantalla, nunca quedarse en blanco.

## Decisions, constraints & rationale

- Todo corre dentro de Bolt usando la base de datos conectada; se descartó Vercel/GitHub. App conectada directamente a Supabase (URL + clave pública anónima), sin servidor intermediario.
- Esquema SQL ya ejecutado como migración: edificio, espacios, reservas (con bloqueo de horarios cruzados), cuentas y storage privado para comprobantes. Permisos corregidos para que el rol público no tenga acceso sin cuenta.
- Pieza de administración (crear/eliminar propietarios en lote, claves temporales, reset) migrada a Edge Function en Supabase; claves/secreto solo en el servidor, nunca visibles en el navegador. No registrar credenciales en memoria.
- Función Edge `admin` tiene una versión pendiente de re-desplegar (robustez del primer arranque + propagación del secreto), bloqueada por límite de despliegues de la sesión. Completar pidiendo "despliega las funciones pendientes" o publicando el proyecto.
- Primer arranque automático ya no falla si todo está creado; edificio "Mi edificio" y espacio de prueba "Piscina" ya existen y pueden eliminarse.
- Incidente "no se ve el proyecto" — evolución:
  1. Causa original: lectura de `import.meta.env` en contexto no interpretado dejaba la app en blanco. Fix aplicado: carga de configuración compatible con la vista previa de Bolt; eliminadas dependencias de rutas antiguas `/api/config` y `/api/admin`.
  2. Diagnóstico posterior (sigue sin verse): la página ya no contiene el fallo anterior; el problema ocurre antes de abrir la página. Bolt muestra "No preview available" porque el proyecto no tiene configurada una forma de iniciar su servidor de vista previa; no llega a cargar `index.html` ni a conectarse con Supabase. Un `404` en consola pertenece al preview interno de Bolt, no a la app. La falta de publicación activa no impide la vista previa.
  3. Plan aprobado: añadir el comando de arranque estándar de Bolt y configurar la vista previa para abrir la pantalla de ingreso; mantener la configuración pública de Supabase; no tocar base de datos, reservas, cuentas ni la función Edge desplegada. Verificar con recarga completa u otra pestaña si Bolt mantiene pantalla anterior.
- Mantener conexión Supabase existente; no recrear base de datos ni tocar reservas.

## Open questions & assumptions

- Pendiente: tras aplicar el arranque, confirmar que aparece la pantalla de ingreso, que el admin entra y se cargan "Mi edificio"/"Piscina" sin errores propios en consola.
- Pendiente: re-desplegar la función `admin` cuando se restablezca el límite de despliegues.
- Pendiente: probar ciclo completo con datos reales (espacios, propietarios de prueba, reserva, aparición en pendientes).
- Pendiente: usuario definirá datos reales del edificio, cuentas Yape, plazos y propietarios dentro de la app.
- Supuesto: la base de datos conectada de Bolt quedó correctamente inicializada por la migración.