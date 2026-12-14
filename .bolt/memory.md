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
- Pieza de administración (crear/eliminar propietarios en lote, claves temporales, reset) migrada a Edge Function en Supabase; claves/secreto guardados en el servidor, nunca visibles en el navegador. Solo la clave pública puede estar en el cliente. No registrar credenciales en memoria.
- Función Edge `admin` tiene una versión pendiente de re-desplegar (ajuste de robustez del primer arranque + propagación del secreto), bloqueada por límite de despliegues de la sesión. Las acciones de propietarios funcionan con la versión desplegada (usan la sesión del admin). Completar pidiendo "despliega las funciones pendientes" o publicando el proyecto.
- Primer arranque automático ya no falla si todo está creado (se ignora silenciosamente); edificio "Mi edificio" y espacio de prueba "Piscina" ya existen y pueden eliminarse.
- Incidente "no se ve el proyecto": la app quedaba en blanco por leer `import.meta.env` en un contexto donde no es interpretado, deteniendo la ejecución antes de dibujar. Fix aplicado según plan aprobado: reemplazar esa carga de configuración por una compatible con la vista previa de Bolt, preparar el arranque del proyecto en Bolt y eliminar dependencias de rutas antiguas `/api/config` y `/api/admin`. Un `404` en consola pertenece al servicio interno de preview de Bolt, no a la app.
- Mantener conexión Supabase existente; no recrear base de datos ni tocar reservas.

## Open questions & assumptions

- Pendiente: verificar tras el fix que el login admin funcione, se carguen edificio/espacio de prueba y no haya errores de arranque en consola.
- Pendiente: re-desplegar la función `admin` cuando se restablezca el límite de despliegues.
- Pendiente: probar ciclo completo con datos reales (espacios, propietarios de prueba, reserva, aparición en pendientes).
- Pendiente: usuario definirá datos reales del edificio, cuentas Yape, plazos y propietarios dentro de la app.
- Supuesto: la base de datos conectada de Bolt quedó correctamente inicializada por la migración.