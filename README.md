<<<<<<< HEAD
# AbastoZona

App móvil en Flutter para consultar puntos de distribución de garrafas de gas (GLP), agua e insumos básicos por zona, con su estado de disponibilidad y precio referencial. Guarda las zonas favoritas en el celular para verlas sin conexión.

Materia: Programación Móvil – Universidad Privada del Valle

## Integrantes

| Integrante | Rol |
| --- | --- |
| Alaitz Keyra Felipez Ledezma | Líder de proyecto / Scrum Master |
| Jhoel Sebastian Mollo Ramirez | Repositorio y configuración |
| Hugo Santiago Nava Gonzales | Diseño de interfaz (UI) |

## Funciones del MVP

- Lista de puntos de distribución por zona
- Estado: Disponible, Poco stock, Agotado
- Filtros por zona, tipo de insumo y estado
- Detalle de cada punto
- Reportar el estado de un punto
- Zonas favoritas sin conexión (SQLite)

## Cómo ejecutar

La primera vez, dentro de la carpeta del proyecto:

```bash
flutter create .
flutter pub get
flutter run
```

`flutter create .` genera las carpetas de Android, iOS y web sin tocar lo que ya está en `lib/`.

## Ramas

- `main`: versión estable
- `develop`: avances del equipo
- `feature/...`: una rama por tarea

## Tablero de Trello

(agregar enlace)

## Estructura

```
lib/
  main.dart
  models/      clases de datos
  screens/     pantallas
  widgets/     widgets reutilizables
  database/    manejo de SQLite
test/
```
=======
# Proyecto_PM2
>>>>>>> d0effdd33be5fa836ce878c89c6fa7723c64150a
