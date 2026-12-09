# AbastoZona 2.0: entrega final

Programación Móvil, Universidad Privada del Valle. Diciembre de 2026.

Equipo: Alaitz Keyra Felipez Ledezma (líder / Scrum Master), Jhoel Sebastian Mollo Ramirez (repositorio y configuración), Hugo Santiago Nava Gonzales (diseño de interfaz).

## 1. Estado de los entregables

| Entregable | Estado | Evidencia |
| --- | --- | --- |
| Aplicación completamente funcional | Listo en web y Android | `flutter build web`, `flutter build apk` |
| MVP terminado y probado | Listo | 21 pruebas de Flutter y 4 de la API, `flutter analyze` sin incidencias |
| Roles de usuario | Listo | Invitado, ciudadano y administrador con panel de administración (ver `README.md`) |
| Mapas | Listo | Pantalla Mapa y mapa en Detalle (OpenStreetMap) |
| Almacenamiento en nube | Listo (modo Comunidad) | API Node con Cloud Firestore, ver `backend/README.md` |
| Autenticación | Listo | Cuenta local (SQLite + PBKDF2) y cuenta Comunidad (API) |
| Almacenamiento local | Listo | SQLite v4 en Android, escritorio y web |
| Documentación final | Este documento, `README.md` y `backend/README.md` | |
| Tablero Trello actualizado y cerrado | A cargo del equipo | Mover todas las tarjetas a *Hecho* |
| Historial de contribuciones en GitHub | Commits de cada integrante en el repositorio | `git shortlog -sn --all` |
| Presentación y defensa | Guion en la sección 5 | |

## 2. Recorrido completo del usuario (demo de 5 minutos)

1. **Splash**: aparece la tecla de la marca con desenfoque y se escribe «abasto zona».
2. **Registro** (*Regístrate*): nombre, correo y contraseña con barra de fuerza; paso 2, elegir zona principal. Sale el sticker «¡LISTO!».
3. **Inicio**: «Hola, Keyra. Así está tu zona hoy». El nombre de la zona tiene una foto moviéndose dentro de las letras; al pasar el dedo las letras cambian de grosor. Cinta de insumos y resumen de la zona con barras animadas.
4. **Puntos**: buscar «agua», abrir *Filtros*, elegir zona/insumo/estado; el contador cambia con efecto scramble.
5. **Detalle y mini bodega**: se despliega el toldo y aparecen los estantes por sección; tocar un estante explica si hay. Llamar a la tienda, ver reseñas, escribir una reseña con estrellas o hacer una queja (suena el aviso y entra por la derecha).
   **Detalle**: la tarjeta vuela a la pantalla de detalle (Hero), el nombre entra letra por letra. Copiar teléfono, ver mapa, horario y reportes.
6. **Reportar estado**: elegir *Pocos insumos*, marcar «Hay fila», escribir un comentario y enviar. Aparece «¡GRACIAS!» y el estado cambia en todas las pantallas.
7. **Mapa**: ver todos los puntos de Cochabamba por color de estado y tocar uno.
8. **Mis zonas**: guardar la zona (corazón). Activar modo avión: el banner pasa a «sin conexión» y los datos siguen ahí.
9. **Perfil**: ver el rol «Ciudadano», cambiar al tema *Terminal neón* y cerrar sesión.
10. **Administrador**: entrar con `admin@abastozona.bo` / `Admin.Cocha2026`, abrir *Panel de administración*, registrar un punto nuevo (aparece en la lista y en el mapa), revisar los reportes con su autor y convertir a un ciudadano en administrador.
11. **Invitado**: con *Explorar sin cuenta* se consulta todo, pero al tocar *Reportar estado* la app pide crear una cuenta.
12. **Comunidad** (opcional, con la API encendida): iniciar sesión en la pestaña *Comunidad*, registrar un punto, reportarlo sin señal (queda en cola) y sincronizar.

## 3. Participación individual

| Integrante | Rol | Qué presenta en la defensa |
| --- | --- | --- |
| Alaitz Keyra Felipez Ledezma | Líder / Scrum Master | Organización en Trello y ramas, modelo de datos y SQLite v3 (tablas, migraciones v1→v2→v3), cuentas locales con PBKDF2, favoritas sin conexión, cola de reportes, integración final y pruebas. |
| Jhoel Sebastian Mollo Ramirez | Repositorio y configuración | Creación del proyecto y del repositorio, estrategia `main`/`develop`/`feature`, revisión de PR, filtros por zona/insumo/estado y flujo de reportar estado. |
| Hugo Santiago Nava Gonzales | Diseño de interfaz | Bocetos y estilos, pantallas de inicio, lista y detalle, backend Comunidad y conexión con Cloud Firestore. |

## 4. Decisiones técnicas

- **Offline primero**: la cuenta local, el catálogo, los reportes y las favoritas viven en SQLite. La app abre y funciona sin red.
- **Nube opcional**: el modo Comunidad usa una API propia (Node.js) que guarda en Cloud Firestore. Flutter nunca escribe directo en Firestore, así las reglas quedan cerradas y la API valida propietario, límites y datos.
- **Seguridad**: contraseñas locales con PBKDF2-HMAC-SHA256 (12 000 iteraciones, sal de 16 bytes); en el servidor, scrypt y tokens con SHA-256.
- **Mapas sin costo**: OpenStreetMap con `flutter_map`, sin clave de API.
- **Fuentes incluidas**: las seis tipografías van dentro de la app para no depender de internet.
- **Diseño**: dos temas que comparten espaciado y animaciones. Todos los colores, tamaños y tiempos salen de `lib/theme/`.

## 5. Guion de defensa técnica (borrador, 10 minutos)

1. **Problema y usuarios** (Keyra, 1 min): escasez de GLP y agua en zonas periurbanas; vecinos que salen sin saber dónde hay stock.
2. **Organización** (Keyra, 1 min): Scrum, Trello con cinco listas, ramas y PR.
3. **Repositorio y flujo de trabajo** (Jhoel, 1 min): ramas, PR revisados, cómo se integró la entrega final.
4. **Demo en vivo** (todos, 4 min): el recorrido de la sección 2, en el celular y en el navegador.
5. **Datos y offline** (Keyra, 1 min): esquema SQLite, migraciones, cola de reportes.
6. **Filtros y reportes** (Jhoel, 1 min): cómo se combinan los filtros y qué guarda un reporte.
7. **Diseño y nube** (Hugo, 1 min): sistema de diseño, efectos de texto y backend con Firestore.
8. **Preguntas**.

Preguntas probables: ¿qué pasa si dos vecinos reportan distinto? (gana el último y el historial muestra ambos); ¿cómo se protege la contraseña? (PBKDF2 con sal, nunca se guarda en texto); ¿por qué API y no Firestore directo? (validación y reglas cerradas); ¿funciona sin internet? (sí, salvo el mapa de fondo y Comunidad).

## 6. Para pasar a producción con la Gobernación

La versión actual es una demostración completa con datos ficticios. Para un piloto real se necesita:

| Paso | Detalle | Costo estimado |
| --- | --- | --- |
| Datos reales | Lista oficial de distribuidores por zona (YPFB, EPSAS/SEMAPA, mercados) y quién la mantiene | Coordinación |
| Hosting de la API | Cloud Run o similar, con HTTPS y dominio | Plan gratuito al inicio; pago por uso al crecer |
| Firebase | Plan Blaze (pago por uso) para Firestore en producción y copias de seguridad | Bajo con pocos miles de usuarios |
| Web pública | Ya preparada: al fusionar en `main`, el flujo `.github/workflows/pages.yml` publica la web en GitHub Pages (activar una vez en *Settings → Pages → GitHub Actions*). Para dominio propio, Firebase Hosting o Netlify con `tool/compilar_web.sh` | Gratuito |
| Mapa | Para mucho tráfico, un proveedor de teselas con plan comercial (MapTiler, Stadia) o servidor propio | Desde planes gratuitos con límite |
| Publicación Android | Cuenta de Google Play Console y keystore propio. El identificador ya es `bo.edu.univalle.abastozona` y la firma de publicación se activa con `android/key.properties` (ver `android/key.properties.example`) | Pago único de 25 USD |
| Moderación | Verificación de establecimientos, reportes falsos, términos de uso y privacidad | Coordinación |
| Notificaciones | Aviso cuando llega abastecimiento a una zona favorita (Firebase Cloud Messaging) | Gratuito |

## 7. Verificación realizada

- `flutter analyze`: sin incidencias.
- `flutter test`: 21 de 21 pruebas aprobadas (incluye la API real con Node).
- `node --test` en `backend/`: 4 de 4 pruebas aprobadas, incluida la de roles.
- `flutter build web --release`: correcto; recorrido completo probado en Chrome en móvil (412 px) y escritorio (1366 px), en claro y oscuro. Capturas en `docs/capturas/`.
- `flutter build apk`: compilar en la laptop del equipo, donde está el SDK de Android (ver README).
