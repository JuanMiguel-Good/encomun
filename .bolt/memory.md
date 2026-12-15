# Project memory

## Product intent & audience

- App "EnComún": gestión de espacios comunes de un edificio (reservas de piscina, parrilla, etc.), administración de propietarios y comprobantes de pago.
- Dominio público: `encomun.life`.
- Audiencia: administrador de edificio sin conocimientos técnicos; quiere que todo funcione dentro de Bolt (sin GitHub ni Vercel) y configurar el resto manualmente desde la app.

## Brand personality & voice

- Comunicación en español, tono cercano y honesto, sin jerga técnica; resúmenes finales con qué cambió y sugerencia de prueba en vista previa.

## Visual design & UX direction

- Módulos: Configuración, Espacios, Propietarios, "Mi cuenta"; reservas con lista de pendientes para administración.
- Propietarios ingresan solo con departamento + "clave de acceso" (6 caracteres, permanente); sin pantallas de contraseña para ellos.
- Preferencia fuerte del usuario: pantallas poco cargadas — una sola acción principal, máximo una secundaria; texto descriptivo mínimo; avisos resumidos ("Faltan 3 datos"); tarjetas con alto visual uniforme y títulos cortos; revisar densidad en móvil y espacio vacío en PC.
- Si la conexión con Supabase falla, mensaje claro en pantalla, nunca blanco.
- Parrilla: franjas pasadas del día en gris como "Ya pasó", no seleccionables para propietarios.
- Ficha de espacio comunica duración en lenguaje simple ("reservas de X h, en la hora que elijas").
- Propietario sin cancelación en reservas en revisión/aprobadas: nota para contactar a administración.
- Logotipo moderno como ícono PWA y favicon; og:image de WhatsApp: imagen del edificio con logo (composición vertical), no el ícono.
- Banner PWA compacto: botón "Descargar" (instalación nativa), "X" que cierra permanentemente por dispositivo; visible para admins y propietarios.
- Onboarding de 4 pasos; guardado con feedback ("Guardando…" → "Datos guardados" → "Siguiente…"); avance automático al completar.
- Orden de Configuración = orden del onboarding: 1) Datos edificio/admin, 2) Espacios, 3) Propietarios, 4) Reglas de reserva ("Primera reserva" en calendario).
- **Implementado**: unificación visual onboarding ↔ Configuración: mismo número, ícono a color pleno, color y estado por paso en pestañas, secciones, panel de Espacios y calendario; onboarding conserva imágenes, solo se redujeron textos repetidos.
- **Implementado**: el engranaje de Configuración (único acceso, en el footer) abre el primer paso incompleto siguiendo el orden del onboarding (Edificio → Espacios → Propietarios → calendario para primera reserva); si todo está completo, abre Edificio con sección de datos desplegada.

## Decisions, constraints & rationale

- Todo corre en Bolt (descartados Vercel/GitHub); app conectada directamente a Supabase, sin servidor intermediario.
- Esquema SQL como migración: edificio, espacios, reservas (bloqueo de horarios cruzados), cuentas, storage privado para comprobantes. RLS: rol público sin acceso sin cuenta.
- Gestión de propietarios (crear/eliminar en lote, claves, reset) en Edge Function `admin` de Supabase; claves solo en servidor, nunca en el navegador. No registrar credenciales en memoria; usuario debe cambiar la credencial de fábrica desde "Mi cuenta".
- Clave de acceso permanente; restablecer genera nueva e invalida la anterior.
- Primer arranque: edificio "Mi edificio" y espacio "Piscina" de prueba eliminables; onboarding solo añade lo faltante, conserva datos existentes.
- Reglas de reserva (app + BD):
  - Propietarios no reservan franjas pasadas o iniciadas del día actual (doble verificación; aviso "Esa hora ya pasó. Elige otra.").
  - Modo "Por hora": duración fija = máximo configurado; inicio libre en hora exacta.
  - Cancelación por propietario solo sin comprobante subido; en revisión/aprobadas no se cancela ni en app ni en BD. Campo "Cancelar hasta (h antes)" obsoleto.
  - Administración cancela cualquier reserva desde el calendario y registra reservas/bloqueos en horarios pasados.
- No recrear la base de datos ni tocar reservas existentes.

## Open questions & assumptions

- ¿El correo obligatorio del administrador en onboarding es el mismo del inicio de sesión?
- Pendiente de verificación en móvil y PC: badges de Configuración con íconos visibles; engranaje abriendo el primer paso incompleto (incluido caso "solo falta primera reserva" → calendario); og:image de WhatsApp al republicar (posible cache busting); ícono/favicon y banner PWA.
- Pendiente de pruebas: ingreso con clave de propietario y admin, restablecer clave; ciclo completo con datos reales; reglas ("Ya pasó", duración fija, cancelación solo sin comprobante); onboarding desde edificio sin configurar.
- Pendiente (ofrecido): eliminar campo obsoleto "Cancelar hasta (h antes)".
- Usuario definirá datos reales (edificio, Yape, plazos, propietarios) dentro de la app.
- Supuesto: la base de datos de Bolt quedó inicializada por la migración.