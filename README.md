# AbastoZona 1.3

Aplicación Flutter para consultar gas GLP, agua e insumos básicos por zona. Incluye una landing fotográfica, una sección destacada de abastos, catálogo con filtros, detalle, reportes y zonas favoritas sin conexión. El modo principal cumple el MVP local del documento de planificación: SQLite y ocho puntos de ejemplo cargados una sola vez. El backend propio se conserva como modo Comunidad opcional.

## Iniciar

Requiere Flutter 3.50 y Dart 3.14. Para los scripts de vista previa y el modo Comunidad, Node.js 22.16 o posterior.

```powershell
flutter pub get
./INICIAR.ps1
```

El script abre http://localhost:8088 y prepara la API Comunidad en http://localhost:8089. Si no existe una compilación web, la genera. Para recompilar tras modificar el código:

```powershell
./COMPILAR_WEB.ps1
```

Para desarrollar con hot reload:

```powershell
./INICIAR.ps1 -Development
# O, sin backend:
flutter run -d edge --web-port 8088
```

## Funciones

- Landing con fotografías locales, navegación y acceso directo a abastos, gas, agua y favoritas.
- Lista con nombre, zona, insumo, disponibilidad, precio, horario y última actualización.
- Búsqueda tolerante a tildes; filtros combinados por zona, insumo y estado; orden por nombre, precio o actualización.
- Detalle con dirección, teléfono copiable, precio, horario, fecha y estado.
- Reportes de disponibilidad con historial, persistidos en una transacción.
- Zonas favoritas y sus puntos disponibles sin conexión y sin necesidad de cuenta en modo local.
- Diseño adaptable, fotos con acercamiento al pasar el cursor, transiciones de categoría y pantalla, Hero entre tarjeta y detalle y confirmaciones animadas. Respeta movimiento reducido y texto ampliado.
- Modo Comunidad con registro, sesión, puntos por propietario, reportes compartidos y favoritas por cuenta; requiere el servidor.

Los ocho puntos iniciales son ficticios y las fotografías representan categorías, no los establecimientos. No se simula stock real ni un servicio de pedidos o entregas.

## Guardado y uso offline

**Android, iOS y macOS:** SQLite mediante sqflite. **Windows y Linux:** SQLite mediante FFI en la carpeta de datos de la aplicación. **Web:** SQLite WebAssembly guardado en IndexedDB, con sus binarios incluidos en web/.

El modo local permite consultar y modificar disponibilidad y favoritas sin acceder al backend. Los datos se conservan al cerrar y reabrir. En web, el almacenamiento pertenece al origen: mantén el mismo puerto; borrar los datos del sitio elimina la base local. El navegador puede aplicar sus políticas de cuota y retención.

COMPILAR_WEB.ps1 compila sin CDN y prepara un service worker propio con los recursos estáticos. Después de una primera carga completa de la compilación servida por HTTP (localhost) o HTTPS, la app puede volver a abrirse sin red. El modo de desarrollo con flutter run no garantiza esa reapertura offline; la base sí conserva sus datos. Comunidad requiere conexión y no sincroniza automáticamente los cambios locales.

## Comunidad

Acceso desde «Abrir modo Comunidad» en la landing. Arranque manual de su API:

```powershell
node backend/server.mjs
```

La base backend/data/abasto.sqlite conserva cuentas, puntos, reportes y favoritas. Empieza vacía y está separada de los ejemplos locales. Para una API distinta: flutter run --dart-define=API_URL=https://tu-servicio.example. Para iniciar directamente con ese repositorio: añadir --dart-define=ABASTO_ONLINE=true.

La sesión del cliente se mantiene en memoria. El usuario creador es el único autorizado a editar o retirar su punto; las reglas también se verifican en el servidor. El contrato se documenta en [backend/README.md](backend/README.md).

## Verificación

```powershell
flutter analyze
flutter test
node --test backend/server.test.mjs
./COMPILAR_WEB.ps1
flutter build apk --debug
```

Las pruebas incluyen navegación desde la landing, abastos con el filtro aplicado, formularios, filtros combinados, reportes, favoritas, recuperación de errores, SQLite tras reapertura, migración desde v1, cliente HTTP contra un servidor real, texto al 200 % y capturas de móvil y escritorio. Las capturas están en test/previews/. Regenerar referencias únicamente después de revisar un cambio de diseño intencional.

## Documentación y recursos

- [Diseño y matriz de requisitos](DISENO_Y_REQUISITOS.md), contrastados con Tarea1_Planificacion_AbastoZona.docx.
- [Créditos de fotografías y tipografía](assets/photos/CREDITOS.md).
- [Desarrollo del backend](DESARROLLO_REAL.md), registro de la etapa 1.2.
- [Primera entrega local](ENTREGA.md) y [avance inicial](AVANCE.md), registros históricos.

Las fotografías, fuentes y binarios SQLite web se incluyen en el proyecto. Las licencias de Manrope y Roboto están en assets/fonts/.

## Equipo

| Integrante | Rol |
| --- | --- |
| Alaitz Keyra Felipez Ledezma | Líder de proyecto / Scrum Master |
| Jhoel Sebastian Mollo Ramirez | Repositorio y configuración |
| Hugo Santiago Nava Gonzales | Diseño de interfaz |

Programación Móvil — Universidad Privada del Valle. Los cambios quedan en el proyecto local. No se publican commits, no se cambia Trello ni se despliega un servicio público.

La entrega Android utiliza firma de depuración y conserva el identificador existente para mantener instalaciones. La publicación en tiendas, pruebas en dispositivos físicos y despliegue público con HTTPS siguen siendo tareas de distribución. Mapas y notificaciones están fuera del MVP definido en la planificación.
