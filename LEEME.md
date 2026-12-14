# EnComún listo para Vercel

Este paquete es el mismo diseño que viste en el prototipo (versión 62), conectado a una base de datos real en Supabase. No hay que pasarlo por Bolt ni por ningún editor: se sube a GitHub tal cual y Vercel lo publica.

## Qué archivos son

Sube todos a la raíz de tu repositorio, con esta forma:

```
index.html            (la aplicación, con el diseño de siempre)
package.json
.gitignore
base-de-datos.sql     (solo se usa una vez, en Supabase)
LEEME.md
api/
   config.js
   admin.js
```

La carpeta `api` tiene que llamarse exactamente así. Si en GitHub subes archivos arrastrándolos, crea primero la carpeta escribiendo `api/config.js` en el nombre del archivo nuevo.

## Paso 1. Crear la base de datos en Supabase (10 minutos)

1. Entra a supabase.com, crea una cuenta y toca "New project". Ponle nombre EnComun, elige una contraseña de base de datos (guárdala) y la región más cercana (South America, São Paulo).
2. Espera a que termine de crearse (1 o 2 minutos).
3. En el menú izquierdo entra a "SQL Editor", toca "New query", pega TODO el contenido de `base-de-datos.sql` y toca "Run". Debe decir "Success".
4. Ve a "Project Settings" y luego "API". Ahí vas a copiar tres datos:
   - Project URL
   - anon public (clave pública)
   - service_role (clave secreta)

La clave service_role es secreta. No la pegues en el chat, en GitHub ni en ningún archivo. Solo va dentro de Vercel, en el paso 3.

## Paso 2. Subir los archivos a GitHub

Sube los archivos de la lista a tu repositorio privado `encomun` (puedes reemplazar lo que haya).

## Paso 3. Publicar en Vercel

1. En vercel.com entra con tu cuenta de GitHub, toca "Add New" y "Project", y elige el repositorio `encomun`.
2. No cambies nada de Framework ni de Build. Abre "Environment Variables" y agrega estas:

| Nombre | Valor |
|---|---|
| SUPABASE_URL | el Project URL del paso 1 |
| SUPABASE_ANON_KEY | la clave anon public |
| SUPABASE_SERVICE_ROLE_KEY | la clave service_role |
| CLAVE_ADMIN_INICIAL | una contraseña que inventes para la administración, de 8 caracteres o más |
| NOMBRE_EDIFICIO | (opcional) el nombre de tu edificio |

3. Toca "Deploy".

## Primer ingreso

1. Abre la dirección que te da Vercel.
2. Usuario: `admin`. Contraseña: la que pusiste en CLAVE_ADMIN_INICIAL.
3. Dentro, en el avatar de arriba, entra a "Mi cuenta" y cambia la contraseña por una tuya.
4. Entra a Configuración y completa: Edificio (lista de departamentos, datos de Yape, plazos), Espacios (piscina, parrilla, etc.) y Propietarios (cada uno recibe una clave temporal que le envías por WhatsApp desde la misma pantalla).

El propietario ingresa con su número de departamento y la clave temporal, y la app le pide crear su propia contraseña.

## Si algo no funciona

- Mensaje "No se pudo conectar con el servidor": falta una variable en Vercel o está mal copiada. Revísalas en Settings y Environment Variables, y haz "Redeploy".
- El administrador no entra: confirma que usas `admin` y la clave de CLAVE_ADMIN_INICIAL, escrita igual.
- Si cambias una variable en Vercel, tienes que volver a publicar (Redeploy) para que tome efecto.

## Opcional: liberar horarios sin comprobante automáticamente

La app ya libera los horarios retenidos y vencidos cada vez que alguien la abre. Si quieres que también se liberen solos cuando nadie la usa, en Supabase entra a Database, luego Extensions, activa `pg_cron`, y en el SQL Editor ejecuta:

```
select cron.schedule('liberar-vencidas','*/5 * * * *','select liberar_vencidas()');
```

## Qué incluye esta versión

- Reservas con bloqueo de horarios cruzados (la base de datos lo impide aunque dos personas reserven a la vez).
- Comprobantes en un almacenamiento privado, visibles solo para la administración y para quien lo subió.
- Cada propietario ve sus reservas y los horarios ocupados de los demás, sin ver nombres ni departamentos.
- Cuentas, claves temporales, desactivar acceso, eliminar, carga en lote.
- Un edificio por instalación.
