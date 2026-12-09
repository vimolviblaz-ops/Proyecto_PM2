// AbastoZona · Bodega en 3D.
// Escena WebGL con luz física: vendedora animada (modelo 3D con esqueleto),
// estantería de madera, productos modelados por sección según su stock,
// sombras suaves, reflejos del ambiente y cámara que se puede girar.
import * as THREE from 'three';
import { GLTFLoader } from 'three/examples/jsm/loaders/GLTFLoader.js';
import { RoomEnvironment } from 'three/examples/jsm/environments/RoomEnvironment.js';
import { RoundedBoxGeometry } from 'three/examples/jsm/geometries/RoundedBoxGeometry.js';
import * as SkeletonUtils from 'three/examples/jsm/utils/SkeletonUtils.js';

const q = new URLSearchParams(location.search);
const OSCURO = q.get('oscuro') === '1';
const REDUCIR = q.get('quieto') === '1' || matchMedia('(prefers-reduced-motion: reduce)').matches;
const ACENTO = new THREE.Color(q.get('acento') ? '#' + q.get('acento') : '#D9714A');
const COLOR_ESTADO = { Disponible: '#5E8C4E', 'Poco stock': '#D9714A', Agotado: '#B8463C' };
const ETIQUETA = { Disponible: 'DISPONIBLE', 'Poco stock': 'POCOS INSUMOS', Agotado: 'AGOTADO' };
// s=Gas GLP:Agotado|Agua:Disponible|...
const SECCIONES = (q.get('s') || 'Gas GLP:Disponible|Agua:Disponible|Alimentos:Poco stock|Higiene:Disponible|Limpieza:Agotado')
  .split('|').map((x) => x.split(':')).filter((x) => x.length === 2).slice(0, 6);

const avisar = (tipo, extra = {}) => {
  const datos = { bodega3d: tipo, ...extra };
  // Dentro de la app de Android llega por un canal JavaScript.
  if (window.Bodega3D?.postMessage) { try { window.Bodega3D.postMessage(JSON.stringify(datos)); } catch (_) {} return; }
  try { parent.postMessage(datos, '*'); } catch (_) {}
};

// ------------------------------------------------------------ renderer
const lienzo = document.getElementById('escena');
let renderer;
try {
  renderer = new THREE.WebGLRenderer({ canvas: lienzo, antialias: true, powerPreference: 'high-performance' });
} catch (e) {
  avisar('error', { motivo: 'webgl' });
  throw e;
}
const movil = Math.min(innerWidth, innerHeight) < 600;
renderer.setPixelRatio(Math.min(devicePixelRatio, movil ? 1.5 : 2));
renderer.outputColorSpace = THREE.SRGBColorSpace;
renderer.toneMapping = THREE.ACESFilmicToneMapping;
renderer.toneMappingExposure = OSCURO ? 0.85 : 1.05;
renderer.shadowMap.enabled = true;
renderer.shadowMap.type = THREE.PCFSoftShadowMap;

const scene = new THREE.Scene();
scene.background = new THREE.Color(OSCURO ? '#14110e' : '#efe6d6');
scene.fog = new THREE.Fog(scene.background, 7, 14);
const pmrem = new THREE.PMREMGenerator(renderer);
scene.environment = pmrem.fromScene(new RoomEnvironment(), 0.04).texture;
scene.environmentIntensity = OSCURO ? 0.35 : 0.6;

const camera = new THREE.PerspectiveCamera(38, 16 / 9, 0.05, 40);
const objetivo = new THREE.Vector3(0.1, 1.12, -0.55);

// ------------------------------------------------------ texturas propias
function lienzoTextura(w, h, pintar) {
  const c = document.createElement('canvas');
  c.width = w; c.height = h;
  pintar(c.getContext('2d'), w, h);
  const t = new THREE.CanvasTexture(c);
  t.colorSpace = THREE.SRGBColorSpace;
  t.anisotropy = renderer.capabilities.getMaxAnisotropy();
  return t;
}
function ruido(ctx, w, h, alpha) {
  const img = ctx.getImageData(0, 0, w, h);
  for (let i = 0; i < img.data.length; i += 4) {
    const n = (Math.random() - 0.5) * alpha;
    img.data[i] += n; img.data[i + 1] += n; img.data[i + 2] += n;
  }
  ctx.putImageData(img, 0, 0);
}
// Madera con vetas: tablas, nudos y variación de tono.
function madera(base, tablas = 6, vertical = false) {
  return lienzoTextura(1024, 1024, (ctx, w, h) => {
    const alto = h / tablas;
    for (let i = 0; i < tablas; i++) {
      const tono = new THREE.Color(base).offsetHSL(0, (Math.random() - 0.5) * 0.06, (Math.random() - 0.5) * 0.08);
      ctx.fillStyle = '#' + tono.getHexString();
      ctx.fillRect(0, i * alto, w, alto);
      for (let v = 0; v < 70; v++) {
        const y = i * alto + Math.random() * alto;
        ctx.strokeStyle = `rgba(40,20,8,${0.04 + Math.random() * 0.08})`;
        ctx.lineWidth = 0.6 + Math.random() * 1.8;
        ctx.beginPath();
        ctx.moveTo(0, y);
        for (let x = 0; x <= w; x += 32) ctx.lineTo(x, y + Math.sin(x / (60 + Math.random() * 40) + v) * 3);
        ctx.stroke();
      }
      if (Math.random() < 0.5) {
        const nx = Math.random() * w, ny = i * alto + alto / 2;
        const g = ctx.createRadialGradient(nx, ny, 1, nx, ny, 14);
        g.addColorStop(0, 'rgba(50,25,10,.55)'); g.addColorStop(1, 'rgba(50,25,10,0)');
        ctx.fillStyle = g; ctx.beginPath(); ctx.ellipse(nx, ny, 22, 9, 0, 0, Math.PI * 2); ctx.fill();
      }
      ctx.fillStyle = 'rgba(20,10,4,.55)';
      ctx.fillRect(0, i * alto, w, 2.5);
    }
    ruido(ctx, w, h, 14);
    if (vertical) { /* se rota con la textura */ }
  });
}
function yeso(color) {
  return lienzoTextura(512, 512, (ctx, w, h) => {
    ctx.fillStyle = color; ctx.fillRect(0, 0, w, h);
    ruido(ctx, w, h, 10);
  });
}
// Letrero o etiqueta con texto nítido.
function rotulo(texto, fondo, { w = 512, h = 128, color = '#fff', tam = 64, radio = 28 } = {}) {
  return lienzoTextura(w, h, (ctx) => {
    ctx.fillStyle = fondo;
    ctx.beginPath(); ctx.roundRect(4, 4, w - 8, h - 8, radio); ctx.fill();
    ctx.fillStyle = color;
    ctx.font = `800 ${tam}px Inter, "Segoe UI", Roboto, sans-serif`;
    ctx.textAlign = 'center'; ctx.textBaseline = 'middle';
    let t = tam;
    while (ctx.measureText(texto).width > w - 40 && t > 18) { t -= 2; ctx.font = `800 ${t}px Inter, "Segoe UI", Roboto, sans-serif`; }
    ctx.fillText(texto, w / 2, h / 2 + 2);
  });
}

// ------------------------------------------------------------ materiales
const mat = {
  piso: new THREE.MeshStandardMaterial({ map: madera('#9a6a42', 8), roughness: 0.55, metalness: 0 }),
  pared: new THREE.MeshStandardMaterial({ map: yeso(OSCURO ? '#4a4038' : '#efe3cc'), roughness: 0.95 }),
  zocalo: new THREE.MeshStandardMaterial({ color: '#6b4a30', roughness: 0.6 }),
  mueble: new THREE.MeshStandardMaterial({ map: madera('#7a5233', 5), roughness: 0.62 }),
  mostrador: new THREE.MeshStandardMaterial({ map: madera('#8c5e3a', 4), roughness: 0.5 }),
  tope: new THREE.MeshPhysicalMaterial({ map: madera('#c49a6c', 3), roughness: 0.32, clearcoat: 0.6, clearcoatRoughness: 0.25 }),
  metal: new THREE.MeshStandardMaterial({ color: '#c9c6bf', metalness: 1, roughness: 0.28 }),
  metalOscuro: new THREE.MeshStandardMaterial({ color: '#3a3a3a', metalness: 0.9, roughness: 0.4 }),
};
mat.piso.map.wrapS = mat.piso.map.wrapT = THREE.RepeatWrapping;
mat.piso.map.repeat.set(3, 3);

// ---------------------------------------------------------------- cuarto
const sombra = (o, cast = true, rec = true) => { o.traverse((m) => { if (m.isMesh) { m.castShadow = cast; m.receiveShadow = rec; } }); return o; };
const caja = (w, h, d, m, r = 0.02) => sombra(new THREE.Mesh(new RoundedBoxGeometry(w, h, d, 3, r), m));

const piso = new THREE.Mesh(new THREE.PlaneGeometry(9, 7), mat.piso);
piso.rotation.x = -Math.PI / 2; piso.receiveShadow = true;
scene.add(piso);
const fondo = new THREE.Mesh(new THREE.PlaneGeometry(9, 4), mat.pared);
fondo.position.set(0, 2, -1.75); fondo.receiveShadow = true;
scene.add(fondo);
// Pared izquierda; la ventana va pegada a ella.
const izq = new THREE.Mesh(new THREE.PlaneGeometry(7, 4), mat.pared);
izq.rotation.y = Math.PI / 2; izq.position.set(-2.3, 2, 1.5); izq.receiveShadow = true;
scene.add(izq);
// Cielo y cerros detrás del vidrio.
const cielo = lienzoTextura(512, 256, (ctx, w, h) => {
  const g = ctx.createLinearGradient(0, 0, 0, h);
  g.addColorStop(0, OSCURO ? '#14213d' : '#7fc0ee'); g.addColorStop(1, OSCURO ? '#3a4a70' : '#e6f3fb');
  ctx.fillStyle = g; ctx.fillRect(0, 0, w, h);
  ctx.fillStyle = OSCURO ? '#22302c' : '#6f9a6c';
  ctx.beginPath(); ctx.moveTo(0, h); ctx.lineTo(0, h * 0.62);
  ctx.quadraticCurveTo(w * 0.25, h * 0.35, w * 0.5, h * 0.58); ctx.quadraticCurveTo(w * 0.75, h * 0.32, w, h * 0.55);
  ctx.lineTo(w, h); ctx.fill();
});
const vista = new THREE.Mesh(new THREE.PlaneGeometry(2.4, 1.4), new THREE.MeshBasicMaterial({ map: cielo, toneMapped: false }));
vista.rotation.y = Math.PI / 2; vista.position.set(-2.295, 1.75, 0.55);
vista.scale.set(0.62, 1.1, 1);
scene.add(vista);
const marcoMat = new THREE.MeshStandardMaterial({ color: '#6a4529', roughness: 0.5 });
// Marco de la ventana: jambas, parteluz, alféizar y dintel.
for (const [h, prof, y, z] of [[1.66, 0.08, 1.75, -0.17], [1.66, 0.08, 1.75, 1.27], [1.6, 0.05, 1.75, 0.55], [0.08, 1.52, 0.96, 0.55], [0.08, 1.52, 2.54, 0.55]]) {
  const m = caja(0.12, h, prof, marcoMat, 0.015);
  m.position.set(-2.27, y, z);
  scene.add(m);
}
const alfeizar = caja(0.24, 0.05, 1.6, marcoMat, 0.015);
alfeizar.position.set(-2.2, 0.93, 0.55);
scene.add(alfeizar);
const vidrio = new THREE.Mesh(new THREE.PlaneGeometry(1.4, 1.5), new THREE.MeshPhysicalMaterial({ transmission: 1, roughness: 0.03, thickness: 0.01, transparent: true, opacity: 0.25 }));
vidrio.rotation.y = Math.PI / 2; vidrio.position.set(-2.27, 1.75, 0.55);
scene.add(vidrio);
const zocalo = caja(9, 0.12, 0.03, mat.zocalo, 0.01);
zocalo.position.set(0, 0.06, -1.73);
scene.add(zocalo);

// ------------------------------------------------------------- luces
const hemi = new THREE.HemisphereLight(OSCURO ? '#6a7aa0' : '#fff6e5', '#6b4a30', OSCURO ? 0.25 : 0.55);
scene.add(hemi);
// Sol que entra por la ventana.
const sol = new THREE.DirectionalLight(OSCURO ? '#9fb3ff' : '#fff1d6', OSCURO ? 0.6 : 2.6);
sol.position.set(-5, 4.2, 0.9);
sol.target.position.set(0.5, 0, -0.4);
sol.castShadow = true;
sol.shadow.mapSize.set(movil ? 1024 : 2048, movil ? 1024 : 2048);
Object.assign(sol.shadow.camera, { left: -3, right: 3, top: 3, bottom: -2, near: 0.5, far: 12 });
sol.shadow.bias = -0.0004; sol.shadow.normalBias = 0.02; sol.shadow.radius = 4;
scene.add(sol, sol.target);
// Lámpara colgante sobre el mostrador.
const lampara = new THREE.Group();
const cable = new THREE.Mesh(new THREE.CylinderGeometry(0.006, 0.006, 1.1), mat.metalOscuro);
cable.position.y = 0.55;
const pantallaGeo = new THREE.LatheGeometry([new THREE.Vector2(0.03, 0.02), new THREE.Vector2(0.06, 0.0), new THREE.Vector2(0.17, -0.11), new THREE.Vector2(0.2, -0.16)], 48);
const pantalla = new THREE.Mesh(pantallaGeo, new THREE.MeshStandardMaterial({ color: '#2f5d50', metalness: 0.6, roughness: 0.35, side: THREE.DoubleSide }));
const foco = new THREE.Mesh(new THREE.SphereGeometry(0.045, 24, 16), new THREE.MeshStandardMaterial({ color: '#fff3cf', emissive: '#ffd890', emissiveIntensity: 0 }));
foco.position.y = -0.1;
const luzLampara = new THREE.PointLight('#ffcf8a', 0, 6, 1.6);
luzLampara.position.y = -0.14;
luzLampara.castShadow = true;
luzLampara.shadow.mapSize.set(512, 512);
luzLampara.shadow.bias = -0.002;
lampara.add(cable, pantalla, foco, luzLampara);
lampara.position.set(-0.75, 2.55, -0.35);
scene.add(sombra(lampara, true, false));

// ------------------------------------------------------------ muebles
const mostrador = new THREE.Group();
const frente = caja(1.7, 0.92, 0.55, mat.mostrador, 0.03);
frente.position.y = 0.46;
const tope = caja(1.82, 0.06, 0.64, mat.tope, 0.02);
tope.position.y = 0.95;
mostrador.add(frente, tope);
for (let i = 0; i < 3; i++) {
  const panel = caja(0.46, 0.62, 0.02, mat.mueble, 0.015);
  panel.position.set(-0.55 + i * 0.55, 0.47, 0.285);
  mostrador.add(panel);
}
mostrador.position.set(-0.75, 0, 0.15);
scene.add(mostrador);
// Balanza sobre el mostrador.
const balanza = new THREE.Group();
const base = caja(0.22, 0.08, 0.16, new THREE.MeshStandardMaterial({ color: '#e7e3da', roughness: 0.4 }), 0.02);
base.position.y = 0.04;
const plato = new THREE.Mesh(new THREE.CylinderGeometry(0.13, 0.1, 0.025, 40), mat.metal);
plato.position.y = 0.12;
balanza.add(base, plato);
balanza.position.set(-0.2, 0.98, 0.15);
scene.add(sombra(balanza));

const ESTANTE = { x0: 0.25, x1: 2.25, z: -1.42, fondo: 0.5, repisas: [0.5, 1.0, 1.5], arriba: 2.0 };
const mueble = new THREE.Group();
const ancho = ESTANTE.x1 - ESTANTE.x0;
const centroX = (ESTANTE.x0 + ESTANTE.x1) / 2;
const trasera = caja(ancho, ESTANTE.arriba, 0.03, mat.mueble, 0.01);
trasera.position.set(centroX, ESTANTE.arriba / 2, ESTANTE.z - ESTANTE.fondo / 2);
mueble.add(trasera);
for (const x of [ESTANTE.x0 - 0.03, ESTANTE.x1 + 0.03]) {
  const lado = caja(0.05, ESTANTE.arriba + 0.05, ESTANTE.fondo + 0.04, mat.mueble, 0.015);
  lado.position.set(x, (ESTANTE.arriba + 0.05) / 2, ESTANTE.z);
  mueble.add(lado);
}
for (const y of [0.05, ...ESTANTE.repisas, ESTANTE.arriba]) {
  const tabla = caja(ancho + 0.06, 0.04, ESTANTE.fondo + 0.04, mat.mueble, 0.012);
  tabla.position.set(centroX, y - 0.02, ESTANTE.z);
  mueble.add(tabla);
}
scene.add(mueble);

// Letrero colgante.
const letrero = new THREE.Mesh(
  new RoundedBoxGeometry(1.1, 0.24, 0.03, 3, 0.04),
  [
    new THREE.MeshStandardMaterial({ color: ACENTO, roughness: 0.5 }), new THREE.MeshStandardMaterial({ color: ACENTO, roughness: 0.5 }),
    new THREE.MeshStandardMaterial({ color: ACENTO, roughness: 0.5 }), new THREE.MeshStandardMaterial({ color: ACENTO, roughness: 0.5 }),
    new THREE.MeshStandardMaterial({ map: rotulo('ABIERTO · BIENVENIDOS', '#' + ACENTO.getHexString(), { w: 1024, h: 224, tam: 96, radio: 40 }), roughness: 0.45 }),
    new THREE.MeshStandardMaterial({ color: ACENTO, roughness: 0.5 }),
  ],
);
letrero.castShadow = true;
const colgante = new THREE.Group();
colgante.add(letrero);
for (const x of [-0.42, 0.42]) {
  const hilo = new THREE.Mesh(new THREE.CylinderGeometry(0.004, 0.004, 0.32), mat.metalOscuro);
  hilo.position.set(x, 0.28, 0);
  colgante.add(hilo);
}
colgante.position.set(centroX, 2.32, ESTANTE.z + 0.25);
scene.add(colgante);

// ----------------------------------------------------------- productos
const fisico = (color, extra = {}) => new THREE.MeshPhysicalMaterial({ color, roughness: 0.35, clearcoat: 0.5, clearcoatRoughness: 0.2, ...extra });
const tornear = (puntos, m, seg = 48) => new THREE.Mesh(new THREE.LatheGeometry(puntos.map(([x, y]) => new THREE.Vector2(x, y)), seg), m);
function etiquetaProducto(texto, fondo, r, h, y) {
  const t = rotulo(texto, fondo, { w: 512, h: 160, tam: 70, radio: 0 });
  const m = new THREE.Mesh(new THREE.CylinderGeometry(r, r, h, 48, 1, true, -Math.PI * 0.55, Math.PI * 1.1), new THREE.MeshStandardMaterial({ map: t, roughness: 0.6 }));
  m.position.y = y;
  return m;
}

const fabricas = {
  'Gas GLP': () => {
    const g = new THREE.Group();
    const cuerpo = tornear([[0, 0], [0.1, 0], [0.112, 0.012], [0.115, 0.04], [0.115, 0.2], [0.11, 0.235], [0.085, 0.262], [0.04, 0.275], [0.03, 0.278], [0, 0.278]], fisico('#cf4b1f', { metalness: 0.35, roughness: 0.3, clearcoat: 1 }));
    const aro = new THREE.Mesh(new THREE.CylinderGeometry(0.1, 0.104, 0.035, 40, 1, true), mat.metalOscuro);
    aro.position.y = 0.017;
    const valvula = new THREE.Mesh(new THREE.CylinderGeometry(0.018, 0.022, 0.05, 24), new THREE.MeshStandardMaterial({ color: '#c8a24a', metalness: 1, roughness: 0.25 }));
    valvula.position.y = 0.3;
    const asa = new THREE.Mesh(new THREE.TorusGeometry(0.07, 0.009, 12, 40, Math.PI), fisico('#8e3410', { metalness: 0.4 }));
    asa.position.y = 0.268;
    g.add(cuerpo, aro, valvula, asa, etiquetaProducto('GLP 10 kg', '#f1e4c8', 0.1165, 0.06, 0.14));
    g.children[g.children.length - 1].material.color.set('#ffffff');
    return g;
  },
  Agua: () => {
    const g = new THREE.Group();
    const agua = new THREE.MeshPhysicalMaterial({ color: '#7cc3f0', transmission: 0.92, roughness: 0.04, thickness: 0.08, ior: 1.33, transparent: true, attenuationColor: '#2a86c8', attenuationDistance: 0.25 });
    const cuerpo = tornear([[0, 0], [0.075, 0], [0.085, 0.01], [0.085, 0.07], [0.08, 0.085], [0.085, 0.1], [0.085, 0.18], [0.075, 0.215], [0.04, 0.245], [0.022, 0.255], [0.022, 0.27], [0, 0.27]], agua);
    const tapa = new THREE.Mesh(new THREE.CylinderGeometry(0.026, 0.026, 0.025, 28), fisico('#1756a8'));
    tapa.position.y = 0.28;
    g.add(cuerpo, tapa, etiquetaProducto('AGUA', '#1f6fb6', 0.0855, 0.05, 0.135));
    return g;
  },
  Alimentos: () => {
    const g = new THREE.Group();
    // Saco de arroz: esfera deformada con arrugas.
    const geo = new THREE.SphereGeometry(0.1, 40, 28);
    const p = geo.attributes.position;
    for (let i = 0; i < p.count; i++) {
      const x = p.getX(i), y = p.getY(i), z = p.getZ(i);
      const s = 1 + Math.sin(x * 60) * 0.015 + Math.sin(z * 55 + y * 20) * 0.012;
      p.setXYZ(i, x * s * (1.05 - Math.max(0, y) * 2.2), y * 1.35, z * s * 0.82 * (1.05 - Math.max(0, y) * 2.2));
    }
    geo.computeVertexNormals();
    const tela = lienzoTextura(256, 256, (ctx, w, h) => {
      ctx.fillStyle = '#d9c39a'; ctx.fillRect(0, 0, w, h);
      for (let i = 0; i < w; i += 3) { ctx.fillStyle = 'rgba(120,90,50,.12)'; ctx.fillRect(i, 0, 1, h); ctx.fillRect(0, i, w, 1); }
      ctx.fillStyle = '#2e7d4f'; ctx.beginPath(); ctx.roundRect(70, 110, 116, 52, 10); ctx.fill();
      ctx.fillStyle = '#fff'; ctx.font = '800 26px sans-serif'; ctx.textAlign = 'center'; ctx.fillText('ARROZ', 128, 145);
    });
    const saco = new THREE.Mesh(geo, new THREE.MeshStandardMaterial({ map: tela, roughness: 0.92 }));
    saco.position.y = 0.135;
    const nudo = new THREE.Mesh(new THREE.TorusGeometry(0.022, 0.008, 10, 24), new THREE.MeshStandardMaterial({ color: '#7a4e2a', roughness: 0.8 }));
    nudo.rotation.x = Math.PI / 2; nudo.position.y = 0.262;
    g.add(saco, nudo);
    return g;
  },
  Higiene: () => {
    const g = new THREE.Group();
    const cuerpo = tornear([[0, 0], [0.048, 0], [0.055, 0.01], [0.055, 0.15], [0.045, 0.18], [0.02, 0.19], [0, 0.19]], fisico('#e58bb0', { roughness: 0.25, clearcoat: 1 }));
    const cuello = new THREE.Mesh(new THREE.CylinderGeometry(0.018, 0.02, 0.03, 24), fisico('#f4f1ec'));
    cuello.position.y = 0.2;
    const bomba = new THREE.Group();
    const tubo = new THREE.Mesh(new THREE.CylinderGeometry(0.008, 0.008, 0.04, 16), fisico('#f4f1ec'));
    tubo.position.y = 0.235;
    const pico = new THREE.Mesh(new THREE.BoxGeometry(0.055, 0.014, 0.016), fisico('#f4f1ec'));
    pico.position.set(0.022, 0.255, 0);
    bomba.add(tubo, pico);
    g.add(cuerpo, cuello, bomba, etiquetaProducto('JABÓN', '#ffffff', 0.0555, 0.06, 0.08));
    g.children[3].material.map = rotulo('JABÓN', '#fff', { w: 512, h: 160, tam: 70, radio: 0, color: '#c0507c' });
    return g;
  },
  Limpieza: () => {
    const g = new THREE.Group();
    const cuerpo = tornear([[0, 0], [0.05, 0], [0.056, 0.012], [0.052, 0.14], [0.03, 0.175], [0.018, 0.18], [0, 0.18]], fisico('#3faf6a', { roughness: 0.22, clearcoat: 1 }));
    const gatillo = new THREE.Group();
    const cabeza = caja(0.035, 0.045, 0.09, fisico('#f0ede6'), 0.01);
    cabeza.position.set(0, 0.205, 0.02);
    const palanca = caja(0.012, 0.05, 0.012, fisico('#d7d2c8'), 0.004);
    palanca.position.set(0, 0.17, 0.05);
    gatillo.add(cabeza, palanca);
    g.add(cuerpo, gatillo, etiquetaProducto('LIMPIA', '#fff7d6', 0.0545, 0.06, 0.075));
    g.children[2].material.map = rotulo('LIMPIA', '#fff7d6', { w: 512, h: 160, tam: 70, radio: 0, color: '#2b7a4b' });
    g.rotation.y = -0.6;
    return g;
  },
};

const productos = [];
const etiquetas = [];
SECCIONES.forEach(([seccion, estado], i) => {
  const fila = Math.floor(i / 2);
  const mitad = ancho / 2;
  const x0 = ESTANTE.x0 + (i % 2) * mitad;
  const y = ESTANTE.repisas[fila];
  const n = estado === 'Disponible' ? 5 : estado === 'Poco stock' ? 2 : 0;
  const fabrica = fabricas[seccion] ?? fabricas.Alimentos;
  for (let k = 0; k < n; k++) {
    const p = fabrica();
    sombra(p);
    p.scale.setScalar(1.3);
    const fx = x0 + 0.13 + k * ((mitad - 0.26) / 4);
    p.position.set(fx, y, ESTANTE.z + (k % 2 ? 0.07 : -0.04));
    p.rotation.y += (Math.random() - 0.5) * 0.5;
    p.userData = { yFinal: y, retraso: 0.9 + i * 0.12 + k * 0.07 };
    p.position.y = y + 1.2;
    p.visible = false;
    scene.add(p);
    productos.push(p);
  }
  // Etiqueta en el canto de la repisa.
  const tag = new THREE.Mesh(
    new THREE.PlaneGeometry(0.5, 0.075),
    new THREE.MeshStandardMaterial({ map: rotulo(`${seccion.toUpperCase()} · ${ETIQUETA[estado] ?? estado}`, COLOR_ESTADO[estado] ?? '#777', { w: 768, h: 116, tam: 54, radio: 24 }), roughness: 0.5 }),
  );
  tag.position.set(x0 + mitad / 2, y - 0.005, ESTANTE.z + ESTANTE.fondo / 2 + 0.024);
  tag.userData = { seccion, estado };
  scene.add(tag);
  etiquetas.push(tag);
  // Sin stock: cartel en la repisa vacía.
  if (n === 0) {
    const cartel = new THREE.Mesh(new THREE.PlaneGeometry(0.42, 0.13), new THREE.MeshStandardMaterial({ map: rotulo('SIN STOCK', '#f5efe4', { w: 512, h: 160, tam: 64, radio: 18, color: '#B8463C' }), roughness: 0.7 }));
    cartel.position.set(x0 + mitad / 2, y + 0.12, ESTANTE.z - 0.05);
    cartel.rotation.x = -0.15;
    cartel.castShadow = true;
    scene.add(cartel);
  }
});

// Unas garrafas en el piso junto al mostrador si se vende gas.
if (SECCIONES.some(([s, e]) => s === 'Gas GLP' && e !== 'Agotado')) {
  for (let k = 0; k < 3; k++) {
    const p = sombra(fabricas['Gas GLP']());
    p.scale.setScalar(1.2);
    p.position.set(1.45 + k * 0.33, 0, -0.55 + (k % 2) * 0.14);
    scene.add(p);
  }
}

// ------------------------------------------------------------ personas
// Modelos 3D con esqueleto; sus animaciones se pasaron a cada esqueleto con
// tool/hornear (rotaciones comparadas en espacio de mundo).
const reloj = new THREE.Clock();
const loader = new GLTFLoader();
const raiz = new URL('.', location.href);
const mixers = [];
let huesos = {};
let tSaludo = 0;

async function cargarPersona({ modelo, clips, x, z, giro, saluda, altura }) {
  const [gltf, animaciones] = await Promise.all([
    loader.loadAsync(new URL(modelo, raiz).href),
    fetch(new URL(clips, raiz)).then((r) => r.json()),
  ]);
  const persona = gltf.scene;
  // Altura real medida con los huesos, de la cabeza a los pies.
  persona.updateMatrixWorld(true);
  const pos = new THREE.Vector3();
  let arriba = -Infinity, abajo = Infinity;
  const mapa = {};
  persona.traverse((o) => {
    if (o.isBone) {
      o.getWorldPosition(pos);
      arriba = Math.max(arriba, pos.y); abajo = Math.min(abajo, pos.y);
      mapa[o.name.replace(/^mixamorig:?/, '')] = o;
    }
    if (o.isMesh) {
      o.castShadow = true; o.receiveShadow = true; o.frustumCulled = false;
      if (o.material) o.material.envMapIntensity = 0.9;
    }
  });
  const escala = altura / (arriba - abajo);
  persona.scale.multiplyScalar(escala);
  persona.position.set(x, -abajo * escala, z);
  persona.rotation.y = giro;
  scene.add(persona);
  const mixer = new THREE.AnimationMixer(persona);
  const reposo = mixer.clipAction(THREE.AnimationClip.parse(animaciones.idle));
  reposo.time = Math.random() * 2;
  reposo.play();
  if (animaciones.agree && !REDUCIR) {
    const asiente = mixer.clipAction(THREE.AnimationClip.parse(animaciones.agree));
    asiente.setLoop(THREE.LoopOnce);
    asiente.weight = 0.7;
    setInterval(() => asiente.reset().fadeIn(0.35).play(), saluda ? 11000 : 7000 + Math.random() * 4000);
  }
  mixers.push(mixer);
  if (saluda) { huesos = mapa; tSaludo = performance.now() / 1000 + 0.6; }
  return persona;
}

// Saludo con la mano derecha, sumado a la animación de reposo.
const qTmp = new THREE.Quaternion();
const eTmp = new THREE.Euler();
const ejeAlzar = new THREE.Vector3();
function saludar(t) {
  const h = huesos;
  if (!h.RightArm || !h.RightForeArm || REDUCIR) return;
  const ts = performance.now() / 1000 - tSaludo;
  if (ts < 0) return;
  const ciclo = (ts % 9) / 9;
  const peso = q.get('saludo') === '1' ? 1 : Math.max(0, Math.sin(Math.min(1, ciclo / 0.4) * Math.PI)) ** 0.7;
  if (peso <= 0.001) return;
  // Apunta cada segmento del brazo a una dirección en el mundo (IK simple).
  const apuntar = (hueso, hijo, destino) => {
    const a0 = hueso.getWorldPosition(new THREE.Vector3());
    const a1 = hijo.getWorldPosition(new THREE.Vector3());
    const actual = a1.sub(a0).normalize();
    const giro = new THREE.Quaternion().setFromUnitVectors(actual, destino.clone().normalize());
    giro.slerp(new THREE.Quaternion(), 1 - peso);
    const mundo = hueso.getWorldQuaternion(new THREE.Quaternion());
    const padre = hueso.parent.getWorldQuaternion(new THREE.Quaternion());
    hueso.quaternion.copy(padre.invert().multiply(giro.multiply(mundo)));
    hueso.updateMatrixWorld(true);
  };
  const r = huesos.Hips ? huesos.Hips.getWorldQuaternion(new THREE.Quaternion()) : new THREE.Quaternion();
  const lado = new THREE.Vector3(-1, 0, 0).applyQuaternion(r);
  const frente = new THREE.Vector3(0, 0, 1).applyQuaternion(r);
  const brazo = lado.clone().multiplyScalar(0.75).add(new THREE.Vector3(0, 0.55, 0)).add(frente.clone().multiplyScalar(0.25));
  apuntar(h.RightArm, h.RightForeArm, brazo);
  const mano = new THREE.Vector3(0, 1, 0).add(lado.clone().multiplyScalar(0.15 + Math.sin(ts * 8) * 0.4)).add(frente.clone().multiplyScalar(0.2));
  if (h.RightHand) apuntar(h.RightForeArm, h.RightHand, mano);
}
// La cabeza del vendedor sigue a la cámara con suavidad.
const vTmp = new THREE.Vector3();
function mirar() {
  const cab = huesos.Head;
  if (!cab) return;
  cab.getWorldPosition(vTmp);
  const giro = THREE.MathUtils.clamp(Math.atan2(camera.position.x - vTmp.x, camera.position.z - vTmp.z), -0.7, 0.7);
  const padre = cab.parent.getWorldQuaternion(new THREE.Quaternion());
  const actual = cab.getWorldQuaternion(new THREE.Quaternion());
  const deseado = new THREE.Quaternion().setFromAxisAngle(new THREE.Vector3(0, 1, 0), giro * 0.6).multiply(actual);
  cab.quaternion.copy(padre.invert().multiply(actual.slerp(deseado, 0.8)));
}

// ---------------------------------------------------- cámara e interacción
let angulo = 0, anguloObjetivo = 0, arrastre = null;
// Arrastre horizontal gira la tienda; el vertical y la rueda se pasan a la
// página para que el desplazamiento no se quede atrapado en la escena.
lienzo.addEventListener('pointerdown', (e) => {
  arrastre = { x: e.clientX, y: e.clientY, a: anguloObjetivo, eje: null };
  lienzo.setPointerCapture(e.pointerId);
});
lienzo.addEventListener('pointerup', () => { arrastre = null; });
lienzo.addEventListener('pointercancel', () => { arrastre = null; });
lienzo.addEventListener('pointermove', (e) => {
  if (!arrastre) return;
  const dx = e.clientX - arrastre.x, dy = e.clientY - arrastre.y;
  if (!arrastre.eje && Math.hypot(dx, dy) > 6) arrastre.eje = Math.abs(dx) > Math.abs(dy) ? 'x' : 'y';
  if (arrastre.eje === 'x') {
    anguloObjetivo = THREE.MathUtils.clamp(arrastre.a + dx * 0.006, -0.55, 0.55);
  } else if (arrastre.eje === 'y' && e.pointerType !== 'mouse') {
    avisar('scroll', { dy: -(e.clientY - (arrastre.ultY ?? arrastre.y)) });
    arrastre.ultY = e.clientY;
  }
});
addEventListener('wheel', (e) => { e.preventDefault(); avisar('scroll', { dy: e.deltaY }); }, { passive: false });
addEventListener('message', (e) => {
  if (e.data?.bodega3d === 'pausa') pausado = !!e.data.valor;
});
let pausado = false;

function ajustar() {
  const w = innerWidth, h = innerHeight;
  renderer.setSize(w, h, false);
  camera.aspect = w / h;
  camera.fov = w / h < 1.4 ? 46 : 38;
  camera.updateProjectionMatrix();
}
addEventListener('resize', ajustar);
ajustar();

// ------------------------------------------------------------------ bucle
const facil = (x) => 1 - Math.pow(1 - x, 3);
const rebote = (x) => {
  const n1 = 7.5625, d1 = 2.75;
  if (x < 1 / d1) return n1 * x * x;
  if (x < 2 / d1) return n1 * (x -= 1.5 / d1) * x + 0.75;
  if (x < 2.5 / d1) return n1 * (x -= 2.25 / d1) * x + 0.9375;
  return n1 * (x -= 2.625 / d1) * x + 0.984375;
};
let t0 = null;
let primerCuadro = true;
renderer.setAnimationLoop((ms) => {
  if (pausado || document.hidden) return;
  if (t0 === null) t0 = ms;
  const t = REDUCIR ? 99 : (ms - t0) / 1000;
  const dt = Math.min(reloj.getDelta(), 0.05);

  // Entrada: la cámara avanza desde la puerta.
  const e = facil(Math.min(1, t / 2.2));
  angulo += (anguloObjetivo - angulo) * 0.08;
  const vaiven = REDUCIR ? 0 : Math.sin(t * 0.25) * 0.12;
  const radio = 4.0 + (1 - e) * 2.2;
  const a = angulo + vaiven - 0.08;
  camera.position.set(objetivo.x + Math.sin(a) * radio, 1.7 + (1 - e) * 0.25, objetivo.z + Math.cos(a) * radio);
  camera.lookAt(objetivo);

  // La lámpara se enciende y titila apenas.
  const enc = Math.min(1, Math.max(0, (t - 0.4) / 0.6));
  const tit = 0.96 + 0.04 * Math.sin(t * 13) * Math.sin(t * 5.3);
  luzLampara.intensity = (OSCURO ? 5 : 3.2) * enc * tit;
  foco.material.emissiveIntensity = 2.5 * enc * tit;
  lampara.rotation.z = Math.sin(t * 0.9) * 0.015;
  colgante.rotation.z = Math.sin(t * 0.7 + 1) * 0.02 + (t < 2.5 ? Math.sin(t * 6) * 0.12 * (1 - t / 2.5) : 0);

  // Los productos caen a su repisa con rebote.
  for (const p of productos) {
    const k = (t - p.userData.retraso) / 0.6;
    if (k <= 0) continue;
    p.visible = true;
    p.position.y = p.userData.yFinal + (1 - rebote(Math.min(1, k))) * 0.5;
  }

  for (const m of mixers) m.update(REDUCIR ? 0 : dt);
  if (mixers.length) {
    scene.updateMatrixWorld();
    saludar(t);
    mirar();
  }
  renderer.render(scene, camera);
  if (primerCuadro) { primerCuadro = false; avisar('listo'); }
});

cargarPersona({ modelo: 'vendedor.glb', clips: 'clips_vendedor.json', x: -0.8, z: -0.42, giro: 0.15, saluda: true, altura: 1.72 })
  .then(() => cargarPersona({ modelo: 'clienta.glb', clips: 'clips_clienta.json', x: 0.62, z: 0.62, giro: -2.0, saluda: false, altura: 1.62 }))
  .catch((err) => { console.error(err); avisar('sin-persona'); });
