# Project memory

## Product intent & audience

- App "EnComún": gestión de espacios comunes de un edificio (reservas de piscina, parrilla, etc.), administración de propietarios y comprobantes de pago.
- Audiencia: administrador de edificio sin conocimientos técnicos; quiere que todo funcione dentro de Bolt (sin GitHub ni Vercel), y configurar el resto manualmente desde la app (datos del edificio, Yape, plazos, propietarios con claves de acceso vía WhatsApp).

## Brand personality & voice

- Comunicación en español, tono cercano y honesto, explicaciones sin jerga técnica; resúmenes finales con qué cambió y sugerencia de prueba en vista previa.

## Visual design & UX direction

- Flujo clave: módulos Configuración, Espacios, Propietarios, "Mi cuenta" (cambio de contraseña admin); reservas con lista de pendientes para administración.
- Propietarios ingresan solo con departamento + "clave de acceso" (6 caracteres, permanente); sin pantalla de creación/cambio de contraseña para ellos. Admin mantiene usuario + contraseña fuerte.
- Preferencia del usuario: pantallas con pocos botones; una sola acción principal y como máximo una secundaria.
- Si la conexión con Supabase falla, mostrar un mensaje claro en pantalla, nunca quedarse en blanco.
- Parrilla de horarios: franjas pasadas del día se muestran como "Ya pasó" (estilo gris) y no son seleccionables para propietarios.
- Ficha de espacio comunica la regla de duración en lenguaje simple (ej. "reservas de X h, en la hora que elijas").
- En paneles de propietario donde no aplica cancelar (en revisión / aprobada), mostrar nota orientando a contactar a la administración en lugar del botón.
- Vista previa de enlace por WhatsApp (og:image): el usuario quiere composición apilada/vertical — imagen arriba de la tarjeta, título y descripción debajo; rechazó la distribución en dos columnas (imagen a la izquierda). La imagen debe replicar la pantalla de ingreso: fondo azul, logo de EnComún arriba, eslogan "Disfruta tu espacio", edificio abajo; formato apaisado recomendado para previews.

## Decisions, constraints & rationale

- Todo corre dentro de Bolt; se descartó Vercel/GitHub. App conectada directamente a Supabase, sin servidor intermediario.
- Esquema SQL ejecutado como migración: edificio, espacios, reservas (bloqueo de horarios cruzados), cuentas y storage privado para comprobantes. RLS corregido: rol público sin acceso sin cuenta.
- Administración de propietarios (crear/eliminar en lote, claves, reset) vive en Edge Function `admin` en Supabase; claves/secreto solo en el servidor, nunca en el navegador. No registrar credenciales en memoria.
- Edge Function `admin` verificada como desplegada.
- Clave de acceso permanente; restablecer clave genera una nueva e invalida la anterior; el mensaje de WhatsApp ya lo explica.
- Credencial de admin por defecto de fábrica; el usuario debe cambiarla desde "Mi cuenta". No almacenar el valor en memoria.
- Primer arranque robustecido: edificio "Mi edificio" y espacio de prueba "Piscina" existen y pueden eliminarse.
- Reglas de reserva aplicadas en app + base de datos (valen de fondo):
  - Propietarios no pueden reservar franjas pasadas o ya iniciadas del día actual (doble verificación: parrilla y al enviar, aviso "Esa hora ya pasó. Elige otra.").
  - Modo "Por hora": duración fija = máximo de horas configurado por el admin; inicio libre en hora exacta.
  - Cancelación por propietario: solo solicitudes sin comprobante subido ("Falta tu comprobante"), sin importar la hora; en revisión o aprobadas no se cancelan desde la app ni en BD. Espacios sin costo quedan cubiertos. El campo "Cancelar hasta (h antes)" quedó obsoleto; posible limpieza futura si el usuario lo pide.
  - Administración conserva flexibilidad total: puede cancelar cualquier reserva desde el calendario y registrar reservas/bloqueos en horarios pasados.
- Mantener conexión Supabase existente; no recrear base de datos ni tocar reservas.

## Open questions & assumptions

- Pendiente: regenerar la imagen de vista previa con composición apilada (logo arriba, edificio abajo) y verificar que WhatsApp la muestre encima del título/descripción al republicar.
- Pendiente: probar en vista previa ingreso de propietario con clave de acceso y de admin; probar restablecer clave y que la anterior deje de servir.
- Pendiente: ciclo completo con datos reales (espacios, propietarios de prueba, reserva, aparición en pendientes).
- Pendiente: probar nuevas reglas: franjas "Ya pasó" no seleccionables, aviso al enviar hora vencida, duración fija en modo "Por hora", y cancelación solo sin comprobante.
- Pendiente: usuario cambiará la credencial de admin por defecto desde "Mi cuenta" y definirá datos reales (edificio, Yape, plazos, propietarios) dentro de la app.
- Pendiente (ofrecido al usuario): eliminar el campo obsoleto "Cancelar hasta (h antes)" de la pantalla de reglas.
- Supuesto: la base de datos conectada de Bolt quedó correctamente inicializada por la migración.