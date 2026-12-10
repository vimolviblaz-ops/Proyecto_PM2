# AbastoZona 2.0

Aplicación Flutter (Android y web) para consultar y reportar **dónde hay gas GLP, agua e insumos básicos** en las zonas de Cochabamba. Pensada para momentos de escasez o bloqueos: cada vecino puede ver qué punto tiene stock, a qué precio y a qué hora se actualizó, y avisar a los demás. Funciona sin conexión.

Proyecto final de **Programación Móvil**, Universidad Privada del Valle. Docente: Javier Vasquez Cruz.

| Inicio | Lista | Detalle | Reporte | Tema oscuro |
| --- | --- | --- | --- | --- |
| ![](docs/capturas/03_inicio.png) | ![](docs/capturas/04_puntos.png) | ![](docs/capturas/06_detalle.png) | ![](docs/capturas/09_reportar_gracias.png) | ![](docs/capturas/13_inicio_oscuro.png) |

**Tablero Trello del sprint:** [Proyecto de PM2](https://trello.com/b/Cm9tzqWQ) · **Integrantes:** Alaitz Keyra Felipez Ledezma, Jhoel Sebastian Mollo Ramirez, Hugo Santiago Nava Gonzales.

## Tecnologías

| Requisito | Cómo se cumple |
| --- | --- |
| Flutter, MVVM y rutas | View (`lib/screens`), ViewModel (`AppState`), Repository (`AbastoRepository`); navegación con **go_router** (`lib/router.dart`) |
| Base local | SQLite (`sqflite`, FFI en escritorio, WebAssembly en web), esquema v8 |
| Base en la nube | **Cloud Firestore** a través de la API Node (`backend/firestore_store.mjs`) |
| Autenticación | Cuentas propias: PBKDF2 en el dispositivo y API con scrypt + token; reportar exige sesión (`redirect` de go_router) |
| Mapas | OpenStreetMap con `flutter_map`, marcadores por punto y atribución visible |
| Archivos | Foto de evidencia de cada reporte subida a **Cloudinary** con preset sin firma (`lib/services/cloudinary_service.dart`) |
| Asincronía y errores | `async/await`, indicadores de carga, validación de formularios y mensajes claros |

Más capturas en [docs/capturas](docs/capturas) y el detalle de la entrega en [docs/ENTREGA_FINAL.md](docs/ENTREGA_FINAL.md).

## Funciones

- **Inicio de sesión y registro** con dos tipos de cuenta: *En este dispositivo* (SQLite, funciona sin red) o *Comunidad* (API propia con Cloud Firestore o SQLite en el servidor). También se puede **explorar sin cuenta**.
- **Inicio** con el nombre de tu zona en letras gigantes con una foto en movimiento dentro, cinta de insumos, resumen por estado y puntos cercanos.
- **Lista de puntos** con búsqueda tolerante a tildes, filtros combinados por **zona, insumo y estado**, orden por precio, nombre o actualización.
- **Mapa** de Cochabamba (OpenStreetMap) con los puntos coloreados por estado.
- **Detalle** con estado, mapa, precio, horario, teléfono copiable, porcentaje de disponibilidad reportada e historial de reportes.
- **Reportar estado** en tres pasos (estado, detalles que viste, comentario). En Comunidad, si no hay señal, el reporte **queda en cola** y se envía al reconectar.
- **Zonas favoritas sin conexión**: guardadas en el celular, con banner de conexión, última sincronización, deslizar para quitar y deshacer.
- **Roles**: invitado, ciudadano y administrador (ver la tabla de abajo).
- **Mini bodega animada**: al abrir una tienda se despliega el toldo y aparecen sus estantes por sección (gas, agua, alimentos, higiene, limpieza) con cajas del color de su disponibilidad.
- **Llamar a la tienda**, **reseñas con estrellas** y **quejas** con motivo; el administrador las responde desde su panel.
- **Avisos con sonido** que entran por la derecha y **campana** con contador y panel lateral: respuestas a quejas, cambios en tus zonas, reseñas y quejas nuevas (para administradores). Se pueden silenciar.
- **Bienvenida y mini tutorial** la primera vez que entra cada cuenta (se puede volver a ver desde Perfil).
- **Datos de prueba**: 16 puntos ficticios en 5 zonas con coordenadas, inventario por sección, 14 reseñas y 3 quejas.
- **Panel de administración**: resumen del catálogo con contadores animados, alta, edición y retiro de puntos, todos los reportes con su autor y asignación de roles.
- **Perfil**: rol, tema *Crema editorial* o *Terminal neón*, zona principal, historial de reportes y cierre de sesión.
- Diseño adaptable (barra inferior en móvil, riel lateral en web), accesible con lector de pantalla, texto ampliado al 200 % y movimiento reducido.

### Animaciones y efectos de texto

Scramble (letras aleatorias que se fijan), split text (letras que entran una por una), texto con foto dentro de las letras, peso variable al pasar el dedo, cinta infinita sólida y de contorno, máquina de escribir con cursor, stickers con "pop", sacudida de campos con error, botones que se encogen al tocar, esqueletos con brillo, lupa que busca, glow que respira en el estado "Disponible", transición de tarjeta a detalle con Hero y cambio de tema animado. Todo respeta la opción de reducir movimiento del sistema.

## Roles y permisos

| Acción | Invitado | Ciudadano | Administrador |
| --- | :-: | :-: | :-: |
| Consultar puntos, filtros, detalle y mapa | Sí | Sí | Sí |
| Reportar estado y guardar zonas sin conexión | No (se le invita a crear cuenta) | Sí | Sí |
| Historial de sus reportes | No | Sí | Sí |
| Registrar y editar puntos | No | Solo los suyos, en Comunidad | Todos |
| Retirar puntos | No | Solo los suyos, en Comunidad | Todos |
| Panel de administración: resumen, todos los reportes con autor | No | No | Sí |
| Asignar roles | No | No | Sí (en el dispositivo; en Comunidad por configuración del servidor) |

- **Cuenta de administrador de demostración** (modo *En este dispositivo*): `admin@abastozona.bo` / `Admin.Cocha2026`. Se crea sola la primera vez que se abre la app si no hay ningún administrador. Para producción se debe cambiar.
- Un administrador no puede quitarse su propio rol, así siempre queda al menos uno.
- En **Comunidad** los administradores se definen en el servidor con `ABASTO_ADMIN_EMAILS` (correos separados por comas). Así nadie puede darse permisos desde la app.

## Cómo ejecutarla

Requiere **Flutter 3.50** (Dart 3.14). Para el modo Comunidad, **Node.js 22.16** o posterior.

```bash
flutter pub get
flutter run -d chrome          # web
flutter run -d <dispositivo>   # Android
```

Las fotos de evidencia de los reportes se suben a la cuenta de Cloudinary del equipo (cloud name `swyberc0`, *upload preset* `proyecto-movil` en modo **Unsigned**, carpeta `abastozona/reportes`). Ninguno de los dos datos es secreto y el API secret nunca va en la app. Para usar otra cuenta:

```bash
flutter run --dart-define=CLOUDINARY_CLOUD_NAME=<cloud_name> --dart-define=CLOUDINARY_UPLOAD_PRESET=<preset>
```

En Windows también están los scripts del equipo:

```powershell
./INICIAR.ps1                 # compila la web, la sirve en http://localhost:8088 y arranca la API en :8089
./COMPILAR_WEB.ps1            # compilación web con service worker para uso offline
flutter build apk --release   # APK de Android
```

### Modo Comunidad (nube)

```bash
node backend/server.mjs                           # API con SQLite en backend/data
# Con Cloud Firestore:
cd backend && npm install && cd ..
ABASTO_STORAGE=firestore FIREBASE_PROJECT_ID=abastozona node backend/server.mjs
```

Para apuntar la app a otra API: `flutter run --dart-define=API_URL=https://tu-servicio`. Detalles del contrato y de Firestore en [backend/README.md](backend/README.md).

### Publicar la web

```bash
tool/compilar_web.sh                          # build/web listo para cualquier hosting estático
tool/compilar_web.sh --base-href /Proyecto_PM2/   # para GitHub Pages
```

En Windows, `COMPILAR_WEB.ps1` hace lo mismo. Al fusionar en `main`, GitHub Actions publica la web en GitHub Pages (`.github/workflows/pages.yml`) y en cada PR corre el análisis y las pruebas (`ci.yml`).

### APK de publicación

Copia `android/key.properties.example` como `android/key.properties`, crea el keystore con el comando que trae y ejecuta `flutter build apk --release`. Sin ese archivo el APK se firma con la clave de depuración (sirve para probar, no para Google Play).

## Arquitectura

```
lib/
  models/      PuntoDistribucion, Reporte, Usuario
  data/        datos de ejemplo, zonas, catálogo y filtros
  database/    SqliteAbastoRepository (v3), HttpAbastoRepository (Comunidad)
  router.dart  rutas go_router y redirect de acceso protegido
  services/    LocalAuthService (PBKDF2), ComunidadAuthService, CloudinaryService
  state/       AppState: sesión, tema, filtros, favoritas, cola offline
  theme/       colores, tipografías, tiempos de animación y ThemeData
  widgets/
    common/    encabezado, tarjetas, chips, barras, mapa, ventana de editor…
    effects/   scramble, split, máscara, peso variable, marquee, cursor…
  screens/     splash, login, registro, inicio, puntos, filtros, mapa,
               detalle, reportar, favoritas, perfil, formulario de punto
backend/       API Node.js (SQLite o Cloud Firestore)
```

### Almacenamiento

| Plataforma | Base local |
| --- | --- |
| Android / iOS / macOS | SQLite con `sqflite` |
| Windows / Linux | SQLite con FFI |
| Web | SQLite WebAssembly en IndexedDB |

Esquema SQLite v8 (13 tablas; v8 añade `reportes.foto` con la URL de Cloudinary): `puntos` (con coordenadas e inventario por sección), `resenas`, `quejas`, `notificaciones`, `favoritas`, `reportes` (estado, detalles, comentario y autor), `usuarios` (contraseña derivada con PBKDF2-HMAC-SHA256 y sal aleatoria, y rol), `ajustes` (sesión, tema, última sincronización), `cola_reportes` y `cache_comunidad`. La migración desde v1, v2 y v3 conserva los datos existentes (las cuentas antiguas quedan como ciudadanas).

## Pruebas

```bash
flutter analyze               # sin incidencias
flutter test                  # 47 pruebas
cd backend && node --test     # 6 pruebas de la API
```

Cubren: rutas protegidas de go_router, subida a Cloudinary (preset sin firma, límite de tamaño, errores legibles), registro en dos pasos e inicio de sesión, contraseñas con vector de referencia PBKDF2, filtros combinados, detalle, reporte en tres pasos, favoritas, tema oscuro persistente, permisos por rol (invitado bloqueado al reportar, panel del administrador, alta de puntos y cambio de rol), Comunidad con reporte en cola sin señal y sincronización, migraciones SQLite v1 y v2, persistencia tras reabrir, cliente HTTP contra el servidor real y pantallas de 320 px con texto al 200 %.

## Equipo y contribuciones

| Integrante | Rol | Responsabilidades y aportes |
| --- | --- | --- |
| **Alaitz Keyra Felipez Ledezma** ([@keyrafelipez3-droid](https://github.com/keyrafelipez3-droid)) | Líder de proyecto / Scrum Master | Tema y MVP, tablero Trello, documentación. Modelo `PuntoDistribucion`, base SQLite v3 y migraciones, cuentas locales, zonas favoritas sin conexión, cola de reportes, integración final y rediseño 2.0. |
| **Jhoel Sebastian Mollo Ramirez** ([@vimolviblaz-ops](https://github.com/vimolviblaz-ops)) | Repositorio y configuración | Proyecto Flutter y repositorio, ramas `main`/`develop`/`feature`, revisión y unión de PR. Filtros por zona, insumo y estado y función de reportar estado. |
| **Hugo Santiago Nava Gonzales** ([@S0laReX](https://github.com/S0laReX)) | Diseño de interfaz (UI) | Bocetos en Figma, colores y estilos, pantallas de inicio, lista y detalle de la primera entrega, backend Comunidad y soporte Cloud Firestore. |

El historial completo de commits está en GitHub (`git shortlog -sn --all`).

## Licencias y créditos

Fotografías de Unsplash, tipografías OFL de Google Fonts y mapa de © colaboradores de OpenStreetMap: ver [assets/photos/CREDITOS.md](assets/photos/CREDITOS.md). Los ocho puntos de ejemplo son ficticios.
