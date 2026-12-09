# AbastoZona 1.1 — entrega del MVP local

> Registro histórico del modo local. La versión 1.2 y su backend propio se documentan en [DESARROLLO_REAL.md](DESARROLLO_REAL.md).

## Alcance

La aplicación permite explorar ocho puntos de demostración, combinar búsqueda y filtros, ordenar resultados, consultar información completa, guardar zonas y registrar disponibilidad con historial. El alcance local se ha cerrado; no se presenta como un servicio de abastecimiento real.

Android, iOS y macOS utilizan SQLite. Web, Windows y Linux mantienen una vista previa en memoria con un aviso explícito. No se necesita una cuenta ni una conexión para utilizar los datos de la app móvil. Borrar los datos o desinstalar la app elimina su almacenamiento local.

## Experiencia

Explorar presenta un resumen de disponibilidad que también filtra el catálogo. La búsqueda admite palabras en cualquier orden, sin distinguir mayúsculas ni tildes. Los filtros de zona, insumo y estado se combinan; se pueden restablecer. Los órdenes disponibles son el catálogo original, precio ascendente, actualización descendente y nombre.

Mis zonas conserva favoritas y muestra sus puntos. Actividad muestra los reportes, permite volver a su detalle y explica el significado de los estados y las limitaciones de los datos. El detalle permite copiar teléfono y resumen. Un aviso identifica las actualizaciones de más de 24 horas.

La navegación usa una barra inferior en móvil y una barra lateral a partir de 900 px. Los paneles limitan su ancho y las tarjetas se distribuyen según el espacio disponible. La interfaz incluye ilustración vectorial sin descargas, entradas escalonadas, transiciones de pantalla y de iconos, y respuesta al pulsar o pasar el cursor. Las animaciones son finitas y respetan las preferencias de movimiento reducido del sistema.

## Datos y compatibilidad

SQLite pasa de versión 1 a 2 agregando la tabla `reportes`; no reemplaza puntos ni favoritas. Los reportes guardan nombre, zona, estado y fecha como registro histórico. La actualización del punto y la inserción en el historial son atómicas: ante un error ninguna queda guardada parcialmente. Las fechas del historial se muestran con el día, mes y hora locales.

La instancia del repositorio se conserva durante la vida de la aplicación, evitando reiniciar datos en memoria al reconstruir el tema o la interfaz. Los errores de carga y guardado se muestran con recuperación; las acciones se deshabilitan mientras se guardan.

## Verificar

```powershell
flutter pub get
flutter analyze
flutter test
flutter build web --release
flutter build apk --debug
```

Las pruebas cubren búsqueda y orden, filtros combinados, navegación, favoritas, reporte exitoso y fallido, recuperación de carga, historial tras reabrir SQLite, migración desde una base v1, movimiento reducido y tamaño de texto ampliado. La referencia visual se encuentra en `test/previews/inicio.png`; regenerarla solo después de revisar el cambio visual.

Se verificaron 13 pruebas, incluidas capturas de móvil, escritorio y detalle, y el flujo de detalle en 320 px con texto al 200 %. El análisis estático se ejecutó sin incidencias. La comprobación visual y de flujos se realizó con Flutter Test; no equivale a una medición de rendimiento ni a una prueba en un teléfono físico.

## Instalación y entrega

El APK de pruebas se genera en `build/app/outputs/flutter-apk/app-debug.apk`. La salida web está en `build/web` y debe servirse mediante HTTP. El instalador utiliza firma de depuración y conserva el identificador existente `com.example.abasto_zona` para mantener compatibilidad con la instalación anterior.

Antes de distribuir en tiendas faltan la firma de publicación, las pruebas en teléfonos físicos y la validación del contenido con el equipo. iOS requiere macOS y Xcode para compilar y firmar. No se han conectado mapas, autenticación, notificaciones ni un backend: están fuera del alcance documentado del MVP. Para disponibilidad compartida real hacen falta una fuente de datos y reglas de actualización acordadas.
