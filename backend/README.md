# Servicio AbastoZona

API de desarrollo con Node.js 22.16 o posterior y SQLite en disco. Usa módulos incluidos en Node; no necesita `npm install`. Node 22 presenta `node:sqlite` como experimental; el código está verificado con Node 22.17.

```powershell
node backend/server.mjs
```

Escucha en `http://127.0.0.1:8089`. Crea `backend/data/abasto.sqlite` al arrancar. No importa puntos ficticios ni crea cuentas predeterminadas. Los archivos de base de datos y sesiones están excluidos de Git.

## API

Las respuestas usan `{ "data": ... }`; los errores usan `{ "error": { "message": "...", "requestId": "..." } }`. Las escrituras JSON aceptan como máximo 16 KiB. Las peticiones protegidas requieren `Authorization: Bearer <token>`.

| Método | Ruta | Acceso |
| --- | --- | --- |
| GET | `/health` | Público, verifica SQLite |
| POST | `/api/auth/register` | Nombre, correo y contraseña de 10–128 caracteres |
| POST | `/api/auth/login` | Correo y contraseña |
| GET | `/api/auth/me` | Sesión vigente |
| POST | `/api/auth/logout` | Revoca la sesión actual |
| GET | `/api/points` | Catálogo público de puntos activos |
| GET | `/api/points/:id` | Detalle público |
| POST | `/api/points` | Usuario autenticado; asigna propietario |
| PUT | `/api/points/:id` | Propietario o administrador; edita datos del establecimiento |
| DELETE | `/api/points/:id` | Propietario o administrador; retirada lógica |
| POST | `/api/points/:id/reports` | Usuario autenticado; estado compartido y reporte atómicos |
| GET | `/api/reports` | Historial de la cuenta autenticada |
| GET | `/api/admin/reports` | Solo administrador; últimos 500 reportes de todos, con autor |
| GET | `/api/favorites` | Zonas de la cuenta autenticada |
| PUT / DELETE | `/api/favorites` | Guarda o quita `{ "zona": "Centro" }` |

Un punto usa `nombre`, `zona`, `tipoInsumo`, `estado`, `precio`, `horario`, `direccion` y `telefono`. Las zonas e insumos coinciden con el catálogo de Flutter. La API controla propietario, identificador y fecha; no confía en esos campos del cliente. Editar el punto no cambia su disponibilidad: ese cambio debe registrarse como reporte. La retirada conserva los reportes anteriores.

## Persistencia y acceso

Contraseñas derivadas con scrypt y sal aleatoria por cuenta; comparación en tiempo constante. Tokens aleatorios de 256 bits, de los cuales se guarda únicamente SHA-256. Las sesiones caducan a los siete días y se revocan al cerrar sesión. El cliente conserva su token solo en memoria: al cerrar o recargar la app se vuelve a iniciar sesión. Favoritas e historial siguen en la cuenta.

Las fechas de disponibilidad se generan en el servidor. Los reportes actualizan estado e historial dentro de una transacción. Hay límites por IP para autenticación y por cuenta para escrituras de puntos y reportes. No se incluyen contraseñas, tokens ni cuerpos de solicitudes en los registros del servidor.

SQLite utiliza claves foráneas, WAL y espera de bloqueo de cinco segundos. Para respaldar con el servicio en ejecución usa la herramienta de backup de SQLite; no copies únicamente el archivo principal mientras haya escrituras WAL activas. Con el servicio detenido, conserva todo `backend/data`.

## Configuración

| Variable | Valor por defecto |
| --- | --- |
| `HOST` | `127.0.0.1` |
| `PORT` | `8089` |
| `ABASTO_DB` | `backend/data/abasto.sqlite` |
| `ABASTO_ALLOWED_ORIGINS` | `http://localhost:8088,http://127.0.0.1:8088` |
| `ABASTO_ADMIN_EMAILS` | vacío (nadie es administrador). Correos separados por comas |

El rol (`ciudadano` o `administrador`) se devuelve en `usuario.rol` al registrarse, iniciar sesión y en `/api/auth/me`. Se calcula en el servidor a partir de `ABASTO_ADMIN_EMAILS`: la app no puede elevar sus propios permisos.

Para otro origen web, configura su URL exacta en `ABASTO_ALLOWED_ORIGINS`, separando varias con comas. La configuración no habilita un origen universal.

## Pruebas

```powershell
cd backend
node --test
```

Las pruebas usan bases temporales aisladas. Comprueban dos cuentas, acceso de propietario, entradas inválidas, CORS, revocación y caducidad, límites de intentos, reportes atómicos ante fallos y persistencia tras reiniciar. Flutter tiene además una prueba que arranca este servidor en un puerto temporal y utiliza el repositorio HTTP real.

## Publicación posterior

El servicio queda vinculado a la máquina local. Para acceso público se necesita alojamiento, HTTPS delante de la API, un volumen persistente y copias de seguridad. Antes de una apertura pública también faltan verificación y recuperación de correo, moderación de establecimientos/reportes, políticas de privacidad y carga y monitoreo con usuarios reales. No hay verificación oficial del stock ni de identidad del establecimiento.

## Cloud Firestore (modo Comunidad)

En la consola de Firebase, crea **Firestore Database** con ID `(default)`, edición Standard y modo de producción. El backend usa Firebase Admin y credenciales de aplicación de Google. Mantén las reglas de cliente cerradas, porque Flutter llama a esta API y no escribe directamente en Firestore. Usa una identidad con permisos de lectura y escritura de Firestore en ese proyecto (por ejemplo, el rol IAM `roles/datastore.user`).

Para ejecutar desde PowerShell en la raíz:

```powershell
Push-Location backend
npm install
Pop-Location
$env:ABASTO_STORAGE = 'firestore'
$env:FIREBASE_PROJECT_ID = 'abastozona'
# Si usas un archivo de credenciales, déjalo fuera del repositorio:
$env:GOOGLE_APPLICATION_CREDENTIALS = 'C:\ruta-privada\credenciales.json'
node backend/server.mjs
```

También puedes configurar Application Default Credentials mediante `gcloud auth application-default login` y omitir la variable de credenciales si la identidad tiene permisos en el proyecto. Reinicia cualquier instancia anterior de la API antes de usar el puerto 8089. Con estas variables ya configuradas en la sesión de PowerShell, desde la raíz puedes ejecutar ./INICIAR.ps1 para iniciar la API y la vista web juntas. El script comprueba que una API existente en el puerto 8089 use el almacenamiento solicitado. El servidor consulta Firestore antes de empezar a escuchar y falla si la base o las credenciales no están disponibles. `GET /health` indica `storage: firestore` en este modo.

Abre la app web y entra a **Comunidad**. Registra una cuenta de prueba, crea un punto, entra con otra cuenta y reporta su disponibilidad. En la consola de Firestore aparecerán los datos bajo `abastozona/comunidad` (expande sus subcolecciones). Las sesiones vencen a los siete días. Puedes configurar una política TTL para el campo `expires_at` del grupo de colecciones `sessions` para eliminar las vencidas automáticamente.

El modo Comunidad conserva su autenticación propia y guarda cuentas, sesiones, puntos, reportes y favoritas en Firestore cuando se selecciona ese almacenamiento. La base de Comunidad en la nube empieza vacía. Las cuentas y registros previos de SQLite se conservan en su archivo local y no se transfieren automáticamente. Si quitas `ABASTO_STORAGE`, la API vuelve a su base SQLite. La experiencia sin conexión de Flutter sigue usando la base del dispositivo.
