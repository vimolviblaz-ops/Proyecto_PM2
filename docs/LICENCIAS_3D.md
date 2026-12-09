# Modelos y recursos de la bodega en 3D

La escena (`web/bodega3d/`) se arma con three.js (licencia MIT). El código fuente
está en `tool/bodega3d_src/bodega.js` y se empaqueta con esbuild:

```bash
npx esbuild tool/bodega3d_src/bodega.js --bundle --minify --format=iife --outfile=web/bodega3d/bodega.js
```

| Archivo | Origen | Licencia / condiciones |
| --- | --- | --- |
| `vendedor.glb` | Avatar de Ready Player Me incluido en los ejemplos de three.js (`examples/models/gltf/readyplayer.me.glb`) | Términos de Ready Player Me: uso permitido en aplicaciones, sin revender el modelo por separado |
| `clienta.glb` | Personaje "Michelle" de Adobe Mixamo, incluido en los ejemplos de three.js | Términos de Mixamo: uso libre de regalías dentro de proyectos, sin redistribuir el modelo suelto |
| `clips_*.json` | Animaciones "idle" y "agree" del modelo Xbot (Mixamo, ejemplos de three.js), adaptadas a cada esqueleto con `tool/bodega3d_src/hornear.js` | Igual que Mixamo |
| Productos, muebles, texturas de madera y yeso, letreros | Modelados por código en `bodega.js` (geometrías torneadas y materiales físicos) | Propios del proyecto |
| Iluminación de ambiente | `RoomEnvironment` de three.js | MIT |

En Android la escena se abre en un WebView desde https://abastozona.netlify.app
(se puede cambiar con `--dart-define=BODEGA3D_URL=...`). Si no puede cargar (equipo
sin WebGL o sin conexión), la app muestra la versión dibujada de la bodega.
