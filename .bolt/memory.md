# Project memory

## Product intent & audience

- App "EnComún": gestión de espacios comunes de un edificio (reservas de piscina, parrilla, etc.), administración de propietarios y comprobantes de pago.
- Dominio público: `encomun.life`.
- Audiencia: administrador de edificio sin conocimientos técnicos; quiere que todo funcione dentro de Bolt (sin GitHub ni Vercel) y configurar el resto manualmente desde la app.

## Brand personality & voice

- Comunicación en español, tono cercano y honesto, sin jerga técnica; resúmenes finales con qué cambió y sugerencia de prueba en vista previa.
- Reconocer la confusión del usuario como problema de la interfaz (no su culpa); explicar la lógica actual antes de recomendar.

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
- Onboarding de 4 pasos; avance automático al completar; orden igual al de Configuración: 1) Datos edificio/admin, 2) Espacios, 3) Propietarios, 4) Reglas de reserva ("Primera reserva" en calendario).
- **Implementado**: unificación visual onboarding ↔ Configuración: mismo número, ícono a color pleno, color/estado por paso en pestañas, secciones, panel de Espacios y calendario; onboarding conserva imágenes, textos reducidos.
- **Implementado**: el engranaje de Configuración (único acceso, en el footer) abre el primer paso incompleto siguiendo el orden del onboarding; si todo está completo, abre Edificio con datos desplegada.
- **Plan de unificación de administración (modo Plan, pendiente de implementar)**:
  - Estructura única en toda la administración: enlace para volver, título corto, ficha única, acción principal + "Cancelar" como secundaria; pop-ups solo para eliminar y abandonar cambios sin guardar.
  - Espacios: ficha continua sin sensación de pasos (datos e imagen / horario y tarifa / reglas de uso), título "Reglas de uso" (antes "Cómo usar"), botón único "Crear espacio"/"Guardar cambios", eliminación separada como acción peligrosa.
  - Propietarios: "Dar acceso" y edición como pantallas completas (no pop-ups), mismo formato que Espacios; acciones "Restablecer clave", "Activar", "Desactivar", "Eliminar" separadas dentro de la ficha; tras generar clave, resultado en la misma pantalla con clave nueva, "Copiar clave", "Enviar por WhatsApp", "Listo".
  - "Cargar lista": todo en una pantalla (pegar → revisar → "Crear accesos"); resultado en la misma pantalla con cantidad creada, departamentos fallidos, "Copiar claves", "Descargar archivo", "Listo"; resultado visible hasta que el admin lo cierre.
- **Guardado (decisión de diseño pendiente de implementar)**: hoy cada formulario usa una lógica distinta — fuente de confusión detectada por el usuario. Plan acordado:
  - Guardado explícito con botón en todas las secciones de Configuración (Edificio, Departamentos, Datos de pago, Reglas, Espacios; mantener acciones específicas en Mi cuenta y Propietarios como "Crear acceso", "Restablecer clave"); nunca autosave al escribir.
  - Estados uniformes por sección: "Sin cambios pendientes" → "Cambios sin guardar" → "Guardando…" → "Datos guardados ✓"; "No se pudo guardar" con error visible conservando lo escrito; botón desactivado mientras se guarda.
  - Aviso de salida con cambios pendientes, igual en todas las pantallas, con solo "Seguir editando" y "Salir sin guardar".
  - "Generar lista" de departamentos solo genera (no guarda); guardar es acción aparte.
  - Eliminar campo obsoleto "Cancelar hasta (h antes)" y textos de "se guarda al escribir".
- Revisión final pendiente: botones compactos en móvil, acción principal evidente, "Cancelar" nunca parece peligrosa, "Eliminar" siempre distinta y con confirmación.

## Decisions, constraints & rationale

- Todo corre en Bolt (descartados Vercel/GitHub); app conectada directamente a Supabase, sin servidor intermediario.
- Esquema SQL como migración: edificio, espacios, reservas (bloqueo de horarios cruzados), cuentas, storage privado para comprobantes. RLS: rol público sin acceso sin cuenta.
- Gestión de propietarios (crear/eliminar en lote, claves, reset) en Edge Function `admin` de Supabase; claves solo en servidor, nunca en el navegador. No registrar credenciales en memoria; usuario debe cambiar la credencial de fábrica desde "Mi cuenta".
- Clave de acceso permanente; restablecer genera nueva e invalida la anterior.
- Primer arranque: edificio "Mi edificio" y espacio "Piscina" de prueba eliminables; onboarding solo añade lo faltante, conserva datos existentes.
- Reglas de reserva (app + BD):
  - Propietarios no reservan franjas pasadas o iniciadas del día actual (doble verificación; aviso "Esa hora ya pasó. Elige otra.").
  - Modo "Por hora": duración fija = máximo configurado; inicio libre en hora exacta.
  - Cancelación por propietario solo sin comprobante subido; en revisión/aprobadas no se cancela ni en app ni en BD.
  - Administración cancela cualquier reserva desde el calendario y registra reservas/bloqueos en horarios pasados.
- No recrear la base de datos ni tocar reservas existentes.
- Rationale del guardado con botón: el autosave mixto hace que el admin no sepa qué se guardó; un número erróneo en Reglas afecta reservas de inmediato; errores de conexión podrían pasar como guardados.

## Open questions & assumptions

- ¿El correo obligatorio del administrador en onboarding es el mismo del inicio de sesión?
- Pendiente de implementar (usuario aún en modo Plan; cambiar a construcción): unificación de administración (Espacios como ficha continua, Propietarios sin pop-ups, "Cargar lista" con resultado en pantalla) y guardado con botón y estados.
- Pendiente de verificación en móvil y PC: badges de Configuración; engranaje abriendo el primer paso incompleto (incluido caso "solo falta primera reserva" → calendario); og:image de WhatsApp al republicar (posible cache busting); ícono/favicon y banner PWA.
- Pendiente de pruebas: ingreso con clave de propietario y admin, restablecer clave; ciclo completo con datos reales; reglas ("Ya pasó", duración fija, cancelación solo sin comprobante); onboarding desde edificio sin configurar.
- Usuario definirá datos reales (edificio, Yape, plazos, propietarios) dentro de la app.
- Supuesto: la base de datos de Bolt quedó inicializada por la migración.