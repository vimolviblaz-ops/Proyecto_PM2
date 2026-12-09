// Retarget offline: convierte las animaciones de Xbot (Mixamo) al esqueleto
// del modelo destino comparando rotaciones en espacio de mundo.
import * as THREE from 'three';
import { GLTFLoader } from 'three/examples/jsm/loaders/GLTFLoader.js';
const q = new URLSearchParams(location.search);
const L = new GLTFLoader();
const limpiar = (n) => n.replace(/^mixamorig:?/, '');
(async () => {
  const [src, dst] = await Promise.all([L.loadAsync('xbot.glb'), L.loadAsync(q.get('modelo'))]);
  const huesos = (root) => { const m = {}; root.traverse((o) => { if (o.isBone) m[limpiar(o.name)] = o; }); return m; };
  const S = huesos(src.scene), D = huesos(dst.scene);
  src.scene.updateMatrixWorld(true); dst.scene.updateMatrixWorld(true);
  const wq = (o) => o.getWorldQuaternion(new THREE.Quaternion());
  const restS = {}, restD = {};
  for (const n in D) if (S[n]) { restS[n] = wq(S[n]); restD[n] = wq(D[n]); }
  const nombres = Object.keys(restS);
  const mixer = new THREE.AnimationMixer(src.scene);
  const out = {};
  for (const clip of src.animations.filter((c) => ['idle', 'agree'].includes(c.name))) {
    mixer.stopAllAction();
    const acc = mixer.clipAction(clip); acc.play();
    const fps = 30, n = Math.ceil(clip.duration * fps) + 1;
    const tiempos = [], valores = Object.fromEntries(nombres.map((k) => [k, []]));
    // Orden padre → hijo para poder pasar a espacio local.
    const orden = [];
    dst.scene.traverse((o) => { if (o.isBone && restS[limpiar(o.name)]) orden.push(limpiar(o.name)); });
    for (let i = 0; i < n; i++) {
      const t = Math.min(clip.duration, i / fps);
      mixer.setTime(t); src.scene.updateMatrixWorld(true);
      tiempos.push(t);
      for (const k of orden) {
        const delta = wq(S[k]).multiply(restS[k].clone().invert());
        const mundo = delta.multiply(restD[k]);
        const padre = D[k].parent;
        padre.updateMatrixWorld(true);
        const local = wq(padre).invert().multiply(mundo);
        D[k].quaternion.copy(local);
        D[k].updateMatrixWorld(true);
        valores[k].push(...local.toArray().map((v) => +v.toFixed(4)));
      }
    }
    const pista = orden.map((k) => new THREE.QuaternionKeyframeTrack(D[k].name + '.quaternion', tiempos, valores[k]));
    out[clip.name] = THREE.AnimationClip.toJSON(new THREE.AnimationClip(clip.name, clip.duration, pista));
  }
  window.__resultado = JSON.stringify(out);
})().catch((e) => { window.__resultado = 'ERR ' + e; });
