# Alcance de la primera entrega

> Documento histórico de la versión 1.0. La versión actual es la 1.3: véase [README.md](README.md) y [DISENO_Y_REQUISITOS.md](DISENO_Y_REQUISITOS.md). La etapa 1.2 añadió el backend y la 1.3 recupera el modo SQLite local por defecto con landing y fotografías. Los resultados y pendientes de abajo corresponden únicamente a la primera entrega.

Fecha: 4 de diciembre de 2026.

La solicitud de avanzar aproximadamente un 50 % se interpreta como una primera entrega funcional y revisable del proyecto. Es una estimación de etapa, no un porcentaje calculado de horas ni una certificación de preparación para producción. Se han implementado los seis flujos locales del MVP para que la siguiente etapa se pueda probar sobre una app conectada de principio a fin.

## Entregado

| Área | Resultado |
| --- | --- |
| Tecnología | Flutter/Dart; `sqflite` y `path`; sin backend |
| Catálogo | Ocho puntos de prueba, tipos, precios, horarios y estados |
| Filtros | Zona, tipo y estado combinables con búsqueda |
| Detalle | Datos completos y copia de teléfono |
| Reportes | Actualización local de estado y fecha, sin difusión a otros usuarios |
| Favoritas | Guardar/quitar zonas y consultar puntos en SQLite móvil |
| Interfaz | Material 3, diseño adaptable, animaciones y tres bocetos editables en Figma |
| Pruebas | Flujos de interfaz y reapertura de un archivo SQLite real |

## Segunda etapa pendiente

1. Ejecutar pruebas en un dispositivo Android real y, si forma parte de la entrega del equipo, en iOS. Verificar modo avión, suspensión, reinicio y reinstalación; las pruebas de SQLite en escritorio no sustituyen las del plugin móvil.
2. Validar con vecinos el vocabulario, el contraste, el tamaño de texto, la legibilidad en exteriores y el orden de los filtros. Probar lectores de pantalla en dispositivos reales.
3. Confirmar con el docente y el equipo qué puntos de distribución y precios de ejemplo usar; definir quién mantiene los datos locales y cómo mostrar información antigua.
4. Añadir pruebas de fallos de almacenamiento y migraciones cuando cambie el esquema. Esta primera versión crea la base con versión 1 y carga ejemplos una sola vez.
5. Preparar identidad de instalación, iconos y firma de distribución. La estructura Android heredada usa `com.example.abasto_zona`; el perfil propone `com.univalle`. Coordinar ese cambio antes de publicar para no afectar instalaciones existentes.
6. Revisar la entrega con los tres integrantes, organizar cambios en las ramas del repositorio y completar documentación académica y aceptación.

El mapa, las notificaciones, el inicio de sesión y la nube siguen fuera del MVP, como indica el perfil. No se ha contado su ausencia como un fallo de esta entrega.

## Bocetos

https://www.figma.com/design/FbnXvW5l7Y8JLFvtUcdiIa

Tres pantallas con texto editable, auto-layout y componentes reutilizados: Explorar, Detalle del punto y Mis zonas. Paleta verde petróleo `#153F3D`, verde `#21645A`, lima `#D9F279`, fondo `#F5F7F7` y Roboto. Los bocetos son una guía de composición; la app añade iconos, comportamiento y navegación reales.

## Límites conocidos

- Los datos son ficticios y están identificados como demostración en la interfaz.
- Los reportes son personales y locales: no representan stock verificado.
- Web y Windows/Linux son vistas previas sin persistencia; SQLite se usa en las plataformas móviles compatibles.
- No se ha publicado ni enviado nada a los integrantes; el código queda en el espacio de trabajo local.

## Resultados de verificación

- Análisis estático sin incidencias.
- Seis pruebas aprobadas, incluida captura visual y persistencia de un archivo SQLite tras reapertura.
- Vista previa web compilada en modo release.
- Prueba en dispositivo Android/iOS real pendiente; no había uno conectado durante esta entrega.

- APK Android de depuración generado correctamente: build/app/outputs/flutter-apk/app-debug.apk. Es un instalador de prueba, no una publicación firmada para tienda.
