# Project memory

## Product intent & audience

- App "EnComún": gestión de espacios comunes de un edificio (reservas de piscina, parrilla, etc.), administración de propietarios y comprobantes de pago.
- Dominio público: `encomun.life`.
- Audiencia: administrador de edificio sin conocimientos técnicos; quiere que todo funcione dentro de Bolt (sin GitHub ni Vercel) y configurar el resto manualmente desde la app (datos del edificio, Yape, plazos, propietarios con claves de acceso vía WhatsApp).

## Brand personality & voice

- Comunicación en español, tono cercano y honesto, sin jerga técnica; resúmenes finales con qué cambió y sugerencia de prueba en vista previa.

## Visual design & UX direction

- Flujo clave: módulos Configuración, Espacios, Propietarios, "Mi cuenta" (cambio de contraseña admin); reservas con lista de pendientes para administración.
- Propietarios ingresan solo con departamento + "clave de acceso" (6 caracteres, permanente); sin pantalla de creación/cambio de contraseña para ellos. Admin mantiene usuario + contraseña fuerte.
- Preferencia: pantallas con pocos botones; una sola acción principal y como máximo una secundaria. Acciones directas sobre texto guía largo.
- Si la conexión con Supabase falla, mostrar mensaje claro en pantalla, nunca quedarse en blanco.
- Parrilla de horarios: franjas pasadas del día se muestran como "Ya pasó" (gris) y no son seleccionables para propietarios.
- Ficha de espacio comunica la regla de duración en lenguaje simple (ej. "reservas de X h, en la hora que elijas").
- Paneles de propietario sin cancelación aplicable (en revisión / aprobada): nota para contactar a administración en lugar del botón.
- Identidad visual: logotipo moderno como ícono PWA y favicon, centrado y legible en tamaños pequeños.
- Banner PWA: compacto ("Descarga EnComún en tu celular"), un botón "Descargar" que lanza instalación nativa, "X" que cierra permanentemente por dispositivo; sin pasos manuales; no cubre contenido importante; visible para admins y propietarios.
- og:image para WhatsApp: composición apilada/vertical (imagen edificio+logo arriba, luego título y descripción); el og:image es la imagen del edificio con logo, no el ícono.
- Onboarding (decidido): primer paso obligatorio "Datos del edificio y administrador" con la zona "Datos del edificio" desplegada de entrada; campos nombre, dirección, nombres y apellidos del admin, WhatsApp y correo (obligatorio), departamentos. No se avanza sin completar. Guardado con feedback visible ("Guardando…" → "Datos guardados" → "Siguiente: Espacios comunes"); si falta un dato, se indica cuál sin borrar lo escrito. Avance automático al completar.
- Configuración usa el mismo orden que el onboarding: 1) Datos del edificio y administrador, 2) Espacios comunes, 3) Propietarios con acceso, 4) Reglas de reserva.

## Decisions, constraints & rationale

- Todo corre dentro de Bolt; descartados Vercel/GitHub. App conectada directamente a Supabase, sin servidor intermediario.
- Esquema SQL como migración: edificio, espacios, reservas (bloqueo de horarios cruzados), cuentas y storage privado para comprobantes. RLS corregido: rol público sin acceso sin cuenta.
- Administración de propietarios (crear/eliminar en lote, claves, reset) en Edge Function `admin` de Supabase; claves/secreto solo en el servidor, nunca en el navegador. No registrar credenciales en memoria.
- Clave de acceso permanente; restablecer genera una nueva e invalida la anterior.
- Credencial de admin por defecto de fábrica; el usuario debe cambiarla desde "Mi cuenta". No almacenar el valor en memoria.
- Primer arranque robustecido: edificio "Mi edificio" y espacio de prueba "Piscina" eliminables; los datos existentes se conservan y el onboarding solo añade lo faltante (ej. dirección).
- Reglas de reserva en app + base de datos:
  - Propietarios no pueden reservar franjas pasadas o ya iniciadas del día actual (doble verificación: parrilla y al enviar, aviso "Esa hora ya pasó. Elige otra.").
  - Modo "Por hora": duración fija = máximo de horas configurado; inicio libre en hora exacta.
  - Cancelación por propietario: solo solicitudes sin comprobante subido; en revisión o aprobadas no se cancelan desde la app ni en BD. Campo "Cancelar hasta (h antes)" obsoleto; posible limpieza futura.
  - Administración puede cancelar cualquier reserva desde el calendario y registrar reservas/bloqueos en horarios pasados.
- Mantener conexión Supabase existente; no recrear base de datos ni tocar reservas.
- Separación de assets: logo para ícono/favicon; imagen del edificio con logo solo para og:image.

## Open questions & assumptions

- Abierta (para implementación del onboarding): ¿el correo obligatorio del administrador es el mismo que usa para iniciar sesión?
- Pendiente: verificar og:image de WhatsApp al republicar `encomun.life` (puede requerir cache busting).
- Pendiente: verificar ícono/favicon en PC y celular, y el banner PWA (aparece, instala, "X" cierra permanentemente).
- Pendiente: probar en vista previa ingreso de propietario con clave y de admin; restablecer clave y que la anterior deje de servir.
- Pendiente: ciclo completo con datos reales (espacios, propietarios de prueba, reserva, pendientes).
- Pendiente: probar reglas: "Ya pasó" no seleccionable, aviso de hora vencida, duración fija en "Por hora", cancelación solo sin comprobante.
- Pendiente: probar nuevo onboarding desde edificio sin configurar (sección desplegada, bloqueo sin datos, feedback de guardado, orden en Configuración, móvil y PC).
- Pendiente: usuario cambiará la credencial de admin por defecto y definirá datos reales (edificio, Yape, plazos, propietarios) dentro de la app.
- Pendiente (ofrecido): eliminar el campo obsoleto "Cancelar hasta (h antes)".
- Supuesto: la base de datos conectada de Bolt quedó correctamente inicializada por la migración.