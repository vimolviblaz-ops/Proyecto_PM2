# AbastoZona 1.3: diseño y trazabilidad

> Documento histórico de la versión 1.3. La entrega final (2.0) está en [docs/ENTREGA_FINAL.md](docs/ENTREGA_FINAL.md).

Fuente revisada: `D:/Descargas/Tarea1_Planificacion_AbastoZona.docx`, 2 de diciembre de 2026, secciones 1 y 4. El documento define un MVP local, con datos de ejemplo, SQLite y consulta sin conexión. Autenticación, nube, mapas y notificaciones figuran como ampliaciones futuras.

## Dirección de diseño

La fotografía de los alimentos y del mercado será el elemento principal. Se elimina la ilustración genérica como cabecera y se separa la bienvenida de la herramienta de consulta. Abastos tendrá un acceso propio y un tratamiento fotográfico mayor que las otras categorías. La interfaz muestra disponibilidad, precio y actualización como información de consulta, sin simular comercio electrónico ni entregas.

Paleta: pino `#173F35`, hoja `#2F7053`, fondo blanco suave `#F7F9F6`, texto `#20332C`, ámbar `#EDAC48` y bordes `#DDE6DE`. Tipografía Manrope para títulos y lectura. Contenido alineado a la izquierda; páginas limitadas a 1240 px; rejilla adaptable y una sola columna en móvil.

La landing combina cabecera de navegación, hero fotográfico, acceso destacado a abastos, categorías, explicación de uso y pie. El catálogo tiene una cabecera fotográfica más compacta, búsqueda, categorías, filtros y tarjetas con fotos ilustrativas. La animación de bienvenida es finita; las selecciones y aperturas responden a la acción del usuario y respetan movimiento reducido.

## Matriz de requisitos del documento

| Requisito | Implementación | Verificación |
| --- | --- | --- |
| Lista con nombre, zona, insumo, precio y horario | Catálogo y tarjetas | Pruebas de catálogo e interfaz |
| Disponible, Poco stock, Agotado y última actualización | Resumen, tarjetas y detalle | Filtros y reporte con fecha |
| Filtros por zona, insumo y estado | Filtros combinables con búsqueda | Prueba de combinación |
| Detalle: dirección, teléfono, precio, horario, estado | Pantalla de detalle | Navegación y copia |
| Actualizar disponibilidad | Reporte sin cuenta en modo local | Reporte y reapertura de SQLite |
| Favoritas sin conexión en SQLite | Repositorio local por defecto | Persistencia tras cerrar y reabrir |
| Datos de prueba al iniciar | Semilla inicial de ocho puntos, una sola vez | Reapertura sin duplicados |
| Flutter, sqflite y path | Dependencias y repositorio | Análisis y compilación |

El backend se conserva en un modo Comunidad explícito, separado de los datos locales. No sustituye el guardado offline solicitado. El identificador Android existente se conserva para mantener instalaciones; cambiarlo a la organización `com.univalle` crea una instalación diferente y requiere una decisión de distribución del equipo. Los roles, ramas y tablero del documento corresponden a organización del equipo; no se publican commits ni se modifica Trello sin una instrucción específica.

## Evidencia de aceptación

- 17 pruebas de Flutter aprobadas, incluidas capturas de landing, abastos, catálogo, detalle y móvil.
- 3 pruebas de backend aprobadas; la integración Flutter–API usa un servidor real y bases temporales.
- Texto al 200 % en 320 px y movimiento reducido, sin desbordamientos.
- Prueba en Edge mediante Playwright: apertura desde landing, filtro de abastos, detalle, guardar Centro, reportar Poco stock y recargar con el navegador en modo offline. La app volvió a abrir y conservó la favorita y el estado. No se usaron credenciales ni datos reales para esta prueba; el perfil de navegador fue aislado.
- El caché estático propio precarga 44 recursos de la compilación web sin CDN; los datos se guardan por separado en SQLite/IndexedDB. La prueba offline se realiza después de una primera carga completa.

El APK utiliza firma de depuración. La prueba en un teléfono físico y la distribución en tiendas no se consideran sustituidas por las verificaciones de escritorio y navegador.
