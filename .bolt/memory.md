# Project memory

## Product intent & audience

- App "EnComún": gestión de espacios comunes de un edificio (reservas de piscina, parrilla, etc.), administración de propietarios y comprobantes de pago.
- Dominio público: `encomun.life`.
- Audiencia: administrador de edificio sin conocimientos técnicos; quiere que todo funcione dentro de Bolt (sin GitHub ni Vercel), y configurar el resto manualmente desde la app (datos del edificio, Yape, plazos, propietarios con claves de acceso vía WhatsApp).

## Brand personality & voice

- Comunicación en español, tono cercano y honesto, explicaciones sin jerga técnica; resúmenes finales con qué cambió y sugerencia de prueba en vista previa.

## Visual design & UX direction

- Flujo clave: módulos Configuración, Espacios, Propietarios, "Mi cuenta" (cambio de contraseña admin); reservas con lista de pendientes para administración.
- Propietarios ingresan solo con departamento + "clave de acceso" (6 caracteres, permanente); sin pantalla de creación/cambio de contraseña para ellos. Admin mantiene usuario + contraseña fuerte.
- Preferencia del usuario: pantallas con pocos botones; una sola acción principal y como máximo una secundaria. Evitar instrucciones largas en pantalla; preferir acciones directas sobre texto guía.
- Si la conexión con Supabase falla, mostrar un mensaje claro en pantalla, nunca quedarse en blanco.
- Parrilla de horarios: franjas pasadas del día se muestran como "Ya pasó" (estilo gris) y no son seleccionables para propietarios.
- Ficha de espacio comunica la regla de duración en lenguaje simple (ej. "reservas de X h, en la hora que elijas").
- En paneles de propietario donde no aplica cancelar (en revisión / aprobada), mostrar nota orientando a contactar a la administración en lugar del botón.
- Identidad visual: logotipo moderno como ícono de la app (PWA instalable) y favicon; logotipo centrado y legible en tamaños pequeños.
- Descarga PWA: banner compacto dentro de la app ("Descarga EnComún en tu celular") con un único botón principal "Descargar" que lanza la instalación nativa del navegador; "X" visible que cierra el banner de forma permanente en ese dispositivo; no mostrar pasos manuales ni instrucciones largas (solo aviso breve si la instalación no está disponible); no debe cubrir botones, reservas ni información importante; visible para admins y propietarios.
- Vista previa de enlace por WhatsApp (og:image): composición apilada/vertical — imagen (edificio + logotipo) arriba de la tarjeta, debajo el título "EnComún — Reservas de espacios comunes" y descripción breve; rechazó la distribución en dos columnas. El og:image debe ser la imagen del edificio con logo, no el ícono.

## Decisions, constraints & rationale

- Todo corre dentro de Bolt; se descartó Vercel/GitHub. App conectada directamente a Supabase, sin servidor intermediario.
- Esquema SQL ejecutado como migración: edificio, espacios, reservas (bloqueo de horarios cruzados), cuentas y storage privado para comprobantes. RLS corregido: rol público sin acceso sin cuenta.
- Administración de propietarios (crear/eliminar en lote, claves, reset) vive en Edge Function `admin` en Supabase; claves/secreto solo en el servidor, nunca en el navegador. No registrar credenciales en memoria.
- Clave de acceso permanente; restablecer clave genera una nueva e invalida la anterior (el mensaje de WhatsApp ya lo explica).
- Credencial de admin por defecto de fábrica; el usuario debe cambiarla desde "Mi cuenta". No almacenar el valor en memoria.
- Primer arranque robustecido: edificio "Mi edificio" y espacio de prueba "Piscina" existen y pueden eliminarse.
- Reglas de reserva aplicadas en app + base de datos (valen de fondo):
  - Propietarios no pueden reservar franjas pasadas o ya iniciadas del día actual (doble verificación: parrilla y al enviar, aviso "Esa hora ya pasó. Elige otra.").
  - Modo "Por hora": duración fija = máximo de horas configurado por el admin; inicio libre en hora exacta.
  - Cancelación por propietario: solo solicitudes sin comprobante subido ("Falta tu comprobante"); en revisión o aprobadas no se cancelan desde la app ni en BD. El campo "Cancelar hasta (h antes)" quedó obsoleto; posible limpieza futura.
  - Administración conserva flexibilidad total: puede cancelar cualquier reserva desde el calendario y registrar reservas/bloqueos en horarios pasados.
- Mantener conexión Supabase existente; no recrear base de datos ni tocar reservas.
- Separación de assets: imagen del logo para ícono/favicon; imagen del edificio con logo exclusivamente para og:image de WhatsApp.
- Aviso PWA decidido como banner clicable de descarga (no instrucciones); cierre persistente por dispositivo.

## Open questions & assumptions

- Pendiente: verificar que WhatsApp muestre la imagen del edificio arriba del título/descripción al republicar `encomun.life` (puede requerir cache busting).
- Pendiente: verificar ícono/favicon en PC y celular, y el banner de descarga PWA (aparece, botón "Descargar" instala, "X" lo cierra permanentemente).
- Pendiente: probar en vista previa ingreso de propietario con clave y de admin; probar restablecer clave y que la anterior deje de servir.
- Pendiente: ciclo completo con datos reales (espacios, propietarios de prueba, reserva, aparición en pendientes).
- Pendiente: probar reglas: franjas "Ya pasó" no seleccionables, aviso al enviar hora vencida, duración fija en modo "Por hora", cancelación solo sin comprobante.
- Pendiente: usuario cambiará la credencial de admin por defecto desde "Mi cuenta" y definirá datos reales (edificio, Yape, plazos, propietarios) dentro de la app.
- Pendiente (ofrecido): eliminar el campo obsoleto "Cancelar hasta (h antes)".
- Supuesto: la base de datos conectada de Bolt quedó correctamente inicializada por la migración.