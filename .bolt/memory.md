# Project memory

## Product intent & audience

- App "EnComún": gestión de espacios comunes de un edificio (reservas de piscina, parrilla, etc.), administración de propietarios y comprobantes de pago.
- Audiencia: administrador de edificio sin conocimientos técnicos; quiere que todo funcione dentro de Bolt (sin GitHub ni Vercel), y configurar el resto manualmente desde la app (datos del edificio, Yape, plazos, propietarios con claves temporales vía WhatsApp).

## Brand personality & voice

- Comunicación en español, tono cercano y honesto, explicaciones sin jerga técnica (ej. "pieza de servidor", "base de datos conectada de Bolt").

## Visual design & UX direction

- Flujo clave: primer ingreso crea automáticamente edificio + cuenta admin; módulos Configuración, Espacios, Propietarios, "Mi cuenta" (cambio de contraseña); reservas con lista de pendientes para administración.
- Preferencia del usuario: pantallas con pocos botones; una sola acción principal y como máximo una secundaria.
- Si la conexión con Supabase falla, la app debe mostrar un mensaje claro en pantalla, nunca quedarse en blanco.
- Mensajes de error de formularios (ej. cambio de contraseña) deben distinguir claramente las causas reales: contraseñas que no coinciden, igual a la temporal, demasiado común/insegura, o requisitos mínimos no cumplidos; avisos en español y fáciles de entender.

## Decisions, constraints & rationale

- Todo corre dentro de Bolt usando la base de datos conectada; se descartó Vercel/GitHub. App conectada directamente a Supabase (URL + clave pública anónima), sin servidor intermediario.
- Esquema SQL ya ejecutado como migración: edificio, espacios, reservas (con bloqueo de horarios cruzados), cuentas y storage privado para comprobantes. Permisos corregidos para que el rol público no tenga acceso sin cuenta.
- Pieza de administración (crear/eliminar propietarios en lote, claves temporales, reset) migrada a Edge Function en Supabase; claves/secreto solo en el servidor, nunca visibles en el navegador. No registrar credenciales en memoria.
- Función Edge `admin` tiene una versión pendiente de re-desplegar (robustez del primer arranque + propagación del secreto), bloqueada por límite de despliegues de la sesión. Completar pidiendo "despliega las funciones pendientes" o publicando el proyecto.
- Primer arranque automático ya no falla si todo está creado; edificio "Mi edificio" y espacio de prueba "Piscina" ya existen y pueden eliminarse.
- Incidente "no se ve el proyecto": causa original era lectura de `import.meta.env` en contexto no interpretado (fix aplicado); luego diagnóstico de "No preview available" por falta de comando de arranque. Plan aprobado: añadir comando de arranque estándar y abrir la vista previa en la pantalla de ingreso, sin tocar base de datos ni Edge Function.
- Cambio de contraseña: Supabase rechaza contraseñas comunes/inseguras y la app mostraba erróneamente "igual a la temporal"; fix planeado mapea el rechazo a mensajes diferenciados y orienta sobre contraseña segura (≥8 caracteres, letras y números, evitar secuencias). No requiere cambios en base de datos ni cuentas existentes.
- Plan aprobado para simplificar la pantalla de creación de contraseña (demasiados botones): eliminar botón "Ocultar" separado (usar icono de ojo dentro del campo), dejar "Generar contraseña segura" como única acción secundaria (autocompleta ambos campos y los muestra), compactar los 4 requisitos en una lista con marcas de cumplimiento + confirmación "Contraseña lista", y "Guardar y continuar" como único botón principal. Los campos conservan lo escrito ante errores; sin cambios en base de datos.
- Mantener conexión Supabase existente; no recrear base de datos ni tocar reservas.

## Open questions & assumptions

- Pendiente: aplicar el plan de simplificación de la pantalla de contraseña (requiere modo construcción) y verificarlo.
- Pendiente: tras aplicar el arranque, confirmar que aparece la pantalla de ingreso, que el admin entra y se cargan "Mi edificio"/"Piscina" sin errores propios en consola.
- Pendiente: re-desplegar la función `admin` cuando se restablezca el límite de despliegues.
- Pendiente: verificar fix de mensajes de cambio de contraseña (aviso de contraseña insegura con clave común, guardado exitoso con clave segura, reingreso con nueva clave).
- Pendiente: probar ciclo completo con datos reales (espacios, propietarios de prueba, reserva, aparición en pendientes).
- Pendiente: usuario definirá datos reales del edificio, cuentas Yape, plazos y propietarios dentro de la app.
- Supuesto: la base de datos conectada de Bolt quedó correctamente inicializada por la migración.