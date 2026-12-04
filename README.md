# AbastoZona

Aplicación móvil Flutter para consultar gas GLP, agua e insumos básicos por zona. Primera entrega funcional basada en el perfil `Tarea1_Planificacion_AbastoZona.docx`.

## Ejecutar

Requiere Flutter 3.50 y Dart 3.14 (versiones utilizadas en esta entrega). La interfaz usa Material 3 mediante `material_ui`, el paquete recomendado por este SDK. Las fuentes Roboto están incluidas y no requieren internet.

```powershell
cd D:\Descargas\abasto_zona\abasto_zona
flutter pub get
flutter run
```

Para la vista previa en navegador:

```powershell
flutter run -d edge
```

**Android, iOS y macOS:** datos, zonas favoritas y reportes persistidos con SQLite (`sqflite`).
**Web y Windows/Linux:** vista previa en memoria, con aviso visible; los cambios se pierden al cerrar. No es una versión web con persistencia offline.

## Funciones implementadas

- Inicio con disponibilidad resumida y catálogo de ocho puntos de ejemplo en Cochabamba.
- Búsqueda por nombre, zona o dirección; filtros combinables por zona, insumo y disponibilidad.
- Detalle con dirección, teléfono copiable, precio referencial, horario y fecha de actualización.
- Reportes de disponibilidad guardados localmente, reflejados en catálogo y zonas favoritas.
- Guardar y quitar zonas; consultar sus puntos sin conexión en la app móvil.
- Carga, error con reintento, resultados vacíos, prevención de guardados duplicados y mensajes de confirmación.
- Diseño adaptable, navegación inferior, transiciones de pantalla, entrada animada del panel principal y animaciones de selección. Respeta la preferencia de reducir animaciones.

Los establecimientos, teléfonos, horarios, precios y disponibilidades son **datos ficticios de demostración**. No se consultan servicios de stock real ni se comparten reportes entre usuarios.

## Diseño

[Bocetos editables en Figma: Explorar, Detalle y Mis zonas](https://www.figma.com/design/FbnXvW5l7Y8JLFvtUcdiIa).

La captura de la aplicación está en `test/previews/inicio.png`. El alcance y los siguientes pasos están en [AVANCE.md](AVANCE.md).

## Verificación

```powershell
flutter analyze
flutter test
flutter build web --release
flutter build apk --debug
```

Las pruebas verifican filtros combinados, recuperación de búsquedas vacías, navegación, reportes, favoritas, texto ampliado a 130 % en 320 px y persistencia SQLite al cerrar y reabrir un archivo real. La prueba visual utiliza una fecha fija; regenerar su referencia solo tras revisar cambios intencionales:

```powershell
flutter test --update-goldens
```

## Estructura

```text
lib/
  main.dart
  data/demo_data.dart
  database/abasto_repository.dart
  models/punto_distribucion.dart
  screens/inicio_screen.dart
  screens/detalle_screen.dart
  theme/app_theme.dart
  widgets/punto_card.dart
assets/fonts/
test/
```

## Equipo

| Integrante | Rol |
| --- | --- |
| Alaitz Keyra Felipez Ledezma | Líder de proyecto / Scrum Master |
| Jhoel Sebastian Mollo Ramirez | Repositorio y configuración |
| Hugo Santiago Nava Gonzales | Diseño de interfaz |

Programación Móvil — Universidad Privada del Valle.

Las ramas previstas son `main`, `develop` y `feature/...`, con revisión del equipo antes de integrar. Esta entrega modifica el proyecto local; no publica cambios en GitHub ni altera el tablero de Trello.

## Instalador de prueba

Se generó el APK Android en `build/app/outputs/flutter-apk/app-debug.apk`. También se dejó una copia como `AbastoZona_prueba.apk` en la carpeta superior. No ha sido probado en un teléfono conectado y utiliza firma de depuración.
