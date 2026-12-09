# AbastoZona 1.2 — servicio y aplicación conectados

> Registro histórico de la etapa 1.2. En la versión 1.3 el modo local vuelve a ser el principal, el backend se abre como Comunidad desde la landing y se añade persistencia SQLite web. Consultar [README.md](README.md) para los comandos actuales.

La versión 1.2 añade un backend propio y cambia el inicio por defecto a un catálogo persistente compartido. Los ocho puntos ficticios quedan disponibles únicamente mediante `--dart-define=ABASTO_DEMO=true`; no se copian a la base del servicio. La base SQLite móvil anterior se conserva y solo se utiliza en ese modo de demostración.

## Flujos disponibles

1. Consultar el catálogo sin iniciar sesión y actualizarlo con el botón de recarga o deslizando.
2. Crear una cuenta con nombre, correo y contraseña; entrar y cerrar sesión.
3. Registrar un punto con formulario validado. El servicio lo asigna a la cuenta creadora.
4. Editar y retirar puntos propios; el servidor impide modificar puntos de otras cuentas aunque se invoque la API directamente.
5. Reportar disponibilidad desde otra cuenta y consultar el cambio desde la primera.
6. Guardar zonas e historial por cuenta; recuperar ambos al volver a iniciar sesión desde otro cliente del mismo servicio.
7. Conservar historial de puntos retirados y mostrar un aviso al intentar abrirlos.

Los formularios validan nombre, zona, insumo, dirección, horario, teléfono y precio. El servidor repite las validaciones y asigna la fecha. Un reporte fallido no modifica parcialmente el estado. La retirada pide confirmación y oculta el punto sin borrar su historial.

## Arquitectura

```mermaid
flowchart LR
    UI[Flutter: catálogo, cuenta y formularios] --> HTTP[HttpAbastoRepository]
    HTTP --> API[Node: API HTTP y autenticación]
    API --> DB[(SQLite: cuentas, puntos, reportes y favoritas)]
    Demo[Modo demo explícito] --> Local[Repositorio anterior: SQLite móvil o memoria]
```

No se comunica con servicios externos ni requiere una cuenta cloud. El servidor usa la biblioteca estándar de Node y la app añade `package:http`. `API_URL` configura el destino al compilar. Las sesiones de Flutter se mantienen en memoria; los datos de la cuenta permanecen en SQLite del servidor.

## Arranque

Desde la raíz del proyecto, `./INICIAR.ps1` inicia la API en segundo plano si no está disponible y abre Flutter en Edge. También se pueden usar dos terminales:

```powershell
node backend/server.mjs
```

```powershell
flutter run -d edge --web-port 8088 --dart-define=API_URL=http://localhost:8089
```

En un emulador Android, usar `--dart-define=API_URL=http://10.0.2.2:8089`. Un teléfono físico necesita una dirección alcanzable de la máquina anfitriona y configuración de red adecuada, o una API alojada con HTTPS. El permiso de Internet está incluido en Android; HTTP sin cifrar solo se habilita para compilaciones de depuración. Para una compilación de distribución, utilizar un destino HTTPS.

## Verificación

```powershell
flutter analyze
flutter test
node --test backend/server.test.mjs
flutter build web --release
flutter build apk --debug
```

La prueba `test/api_integration_test.dart` inicia un servidor real con base y puerto temporales. La prueba `test/connected_flow_test.dart` recorre registro, validación, creación, edición, favorita, reporte y retirada desde la interfaz usando un transporte controlado. Las pruebas del backend validan persistencia y autorización independientemente del cliente. Las capturas anteriores corresponden al modo de demostración.

Resultado de esta entrega: 15 pruebas de Flutter y 3 del backend aprobadas; análisis estático sin incidencias. La inspección visual mediante el control de Edge no pudo completarse porque dicho control no consiguió verificar la URL de la ventana. Las pruebas de interfaz y del cliente HTTP real sí se completaron.

## Alcance de esta etapa

El funcionamiento conectado exige que la API esté accesible; no implementa sincronización offline ni actualizaciones en tiempo real. La consulta de cambios se hace al recargar el catálogo. Los registros son aportes de usuarios y requieren confirmación; no son stock verificado oficialmente.

El servicio está preparado para desarrollo y pruebas locales, sin publicación en internet. Para producción faltan alojamiento, HTTPS, recuperación/verificación de cuentas, moderación, pruebas de carga y aceptación en teléfonos físicos. Las instrucciones y el contrato de la API están en [backend/README.md](backend/README.md).
