import { createServer } from 'node:http';
import { openFirestoreStore } from './firestore_store.mjs';
import { DatabaseSync } from 'node:sqlite';
import { randomBytes, scrypt, timingSafeEqual, createHash } from 'node:crypto';
import { promisify } from 'node:util';
import { mkdirSync } from 'node:fs';
import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const derive = promisify(scrypt);
const ZONAS = ['Cala Cala', 'Queru Queru', 'Sacaba', 'Centro', 'Quillacollo'];
const TIPOS = ['Garrafa GLP', 'Agua', 'Otros'];
const ESTADOS = ['Disponible', 'Poco stock', 'Agotado'];
const hash = (text) => createHash('sha256').update(text).digest('hex');
const now = () => new Date().toISOString();
class ApiError extends Error {
  constructor(status, message) { super(message); this.status = status; }
}
function required(value, name, min = 1, max = 160) {
  if (typeof value !== 'string' || value.trim().length < min || value.trim().length > max) {
    throw new ApiError(422, `${name}: debe tener entre ${min} y ${max} caracteres.`);
  }
  return value.trim();
}
function member(value, choices, name) {
  if (!choices.includes(value)) throw new ApiError(422, `${name} no válido.`);
  return value;
}
// Foto de evidencia: solo URL https de Cloudinary (la app la sube antes).
const FOTO_CLOUDINARY = /^https:\/\/res\.cloudinary\.com\/[A-Za-z0-9_-]+\/image\/upload\/\S+$/;
function fotoInput(value) {
  if (value === undefined || value === null || value === '') return '';
  if (typeof value !== 'string' || value.length > 500 || !FOTO_CLOUDINARY.test(value)) {
    throw new ApiError(422, 'Foto no válida: debe ser una imagen de Cloudinary.');
  }
  return value;
}
function pointInput(body) {
  const precio = body.precio;
  if (typeof precio !== 'number' || !Number.isFinite(precio) || precio < 0 || precio > 100000) {
    throw new ApiError(422, 'Precio no válido. Usa un valor entre 0 y 100000.');
  }
  const telefono = required(body.telefono, 'Teléfono', 8, 20);
  if (!/^\+?[\d\s()-]{8,20}$/.test(telefono) || telefono.replace(/\D/g, '').length < 8) {
    throw new ApiError(422, 'Ingresa un teléfono válido de al menos 8 dígitos.');
  }
  return { nombre: required(body.nombre, 'Nombre', 3, 100),
    zona: member(body.zona, ZONAS, 'Zona'), tipoInsumo: member(body.tipoInsumo, TIPOS, 'Insumo'),
    estado: member(body.estado, ESTADOS, 'Estado'), precio: Math.round(precio * 100) / 100,
    horario: required(body.horario, 'Horario', 3, 100),
    direccion: required(body.direccion, 'Dirección', 5, 200), telefono };
}

function publicPoint(point) {
  if (!point || point.deleted_at) return null;
  const { deleted_at, ...fields } = point;
  return fields;
}

function requiredPoint(point) {
  if (!point) throw new ApiError(404, 'El punto ya no está disponible.');
  return point;
}

function verifyOwner(point, owner) {
  if (owner !== undefined && point.propietarioId !== owner) {
    throw new ApiError(403, 'Solo el propietario puede modificar este punto.');
  }
}

function sqliteStore(databasePath) {
  if (databasePath !== ':memory:') mkdirSync(dirname(databasePath), { recursive: true });
  const db = new DatabaseSync(databasePath, { timeout: 5000 });
  db.exec(`PRAGMA foreign_keys = ON; PRAGMA journal_mode = WAL;
    CREATE TABLE IF NOT EXISTS users (
      id INTEGER PRIMARY KEY AUTOINCREMENT, nombre TEXT NOT NULL, email TEXT NOT NULL UNIQUE,
      password_hash TEXT NOT NULL, salt TEXT NOT NULL, created_at TEXT NOT NULL);
    CREATE TABLE IF NOT EXISTS sessions (
      token_hash TEXT PRIMARY KEY, user_id INTEGER NOT NULL REFERENCES users(id), expires_at INTEGER NOT NULL);
    CREATE TABLE IF NOT EXISTS points (
      id INTEGER PRIMARY KEY AUTOINCREMENT, propietarioId INTEGER NOT NULL REFERENCES users(id),
      nombre TEXT NOT NULL, zona TEXT NOT NULL, tipoInsumo TEXT NOT NULL, estado TEXT NOT NULL,
      precio REAL NOT NULL CHECK(precio >= 0), horario TEXT NOT NULL, direccion TEXT NOT NULL,
      telefono TEXT NOT NULL, ultimaActualizacion TEXT NOT NULL, deleted_at TEXT);
    CREATE TABLE IF NOT EXISTS reports (
      id INTEGER PRIMARY KEY AUTOINCREMENT, user_id INTEGER NOT NULL REFERENCES users(id),
      puntoId INTEGER NOT NULL REFERENCES points(id), nombre TEXT NOT NULL, zona TEXT NOT NULL,
      estado TEXT NOT NULL, fecha TEXT NOT NULL, foto TEXT NOT NULL DEFAULT '');
    CREATE TABLE IF NOT EXISTS favorites (
      user_id INTEGER NOT NULL REFERENCES users(id), zona TEXT NOT NULL, PRIMARY KEY(user_id, zona));
    CREATE INDEX IF NOT EXISTS reports_user ON reports(user_id, id DESC);
    CREATE INDEX IF NOT EXISTS points_owner ON points(propietarioId, deleted_at);
    PRAGMA user_version = 1;`);
  // Bases creadas antes de la foto de evidencia: se agrega la columna.
  if (!db.prepare('PRAGMA table_info(reports)').all().some((c) => c.name === 'foto')) {
    db.exec("ALTER TABLE reports ADD COLUMN foto TEXT NOT NULL DEFAULT ''");
  }
  const getPoint = (id) => publicPoint(db.prepare('SELECT * FROM points WHERE id=?').get(id));
  return {
    check: () => db.prepare('SELECT 1').get(),
    close: () => db.close(),
    findUser: (email) => db.prepare('SELECT * FROM users WHERE email=?').get(email),
    createUser(user) {
      const result = db.prepare('INSERT INTO users(nombre,email,password_hash,salt,created_at) VALUES(?,?,?,?,?) ON CONFLICT(email) DO NOTHING')
        .run(user.nombre, user.email, user.password_hash, user.salt, user.created_at);
      return result.changes ? Number(result.lastInsertRowid) : null;
    },
    sessionUser: (token, clock) => db.prepare('SELECT u.id,u.nombre,u.email FROM users u JOIN sessions s ON u.id=s.user_id WHERE s.token_hash=? AND s.expires_at>?').get(token, clock),
    createSession(token, id, expires, clock) {
      db.prepare('DELETE FROM sessions WHERE expires_at<=?').run(clock);
      db.prepare('INSERT INTO sessions VALUES(?,?,?)').run(token, id, expires);
    },
    deleteSession: (token) => db.prepare('DELETE FROM sessions WHERE token_hash=?').run(token),
    deleteUserSessions: (id) => db.prepare('DELETE FROM sessions WHERE user_id=?').run(id),
    updatePassword: (id, passwordHash, salt) =>
      db.prepare('UPDATE users SET password_hash=?, salt=? WHERE id=?').run(passwordHash, salt, id),
    getPoint,
    listPoints: () => db.prepare('SELECT * FROM points WHERE deleted_at IS NULL ORDER BY id DESC').all().map(publicPoint),
    createPoint(point) {
      const result = db.prepare(`INSERT INTO points(propietarioId,nombre,zona,tipoInsumo,estado,precio,horario,direccion,telefono,ultimaActualizacion)
        VALUES(:propietarioId,:nombre,:zona,:tipoInsumo,:estado,:precio,:horario,:direccion,:telefono,:ultimaActualizacion)`).run(point);
      return getPoint(Number(result.lastInsertRowid));
    },
    changePoint(id, fields, { owner, reporter, foto = '' }) {
      db.exec('BEGIN IMMEDIATE');
      try {
        const point = requiredPoint(getPoint(id));
        verifyOwner(point, owner);
        if (reporter !== undefined) {
          db.prepare('UPDATE points SET estado=?,ultimaActualizacion=? WHERE id=?').run(fields.estado, fields.ultimaActualizacion, id);
          db.prepare('INSERT INTO reports(user_id,puntoId,nombre,zona,estado,fecha,foto) VALUES(?,?,?,?,?,?,?)')
            .run(reporter, id, point.nombre, point.zona, fields.estado, fields.ultimaActualizacion, foto);
        } else if (fields.deleted_at) {
          db.prepare('UPDATE points SET deleted_at=? WHERE id=?').run(fields.deleted_at, id);
        } else {
          db.prepare('UPDATE points SET nombre=:nombre,zona=:zona,tipoInsumo=:tipoInsumo,precio=:precio,horario=:horario,direccion=:direccion,telefono=:telefono WHERE id=:id')
            .run({ ...fields, id });
        }
        db.exec('COMMIT');
        return publicPoint({ ...point, ...fields });
      } catch (error) {
        db.exec('ROLLBACK');
        throw error;
      }
    },
    listAllReports: () => db.prepare(`SELECT r.puntoId,r.nombre,r.zona,r.estado,r.fecha,r.foto,u.nombre AS autor
      FROM reports r JOIN users u ON u.id=r.user_id ORDER BY r.id DESC LIMIT 500`).all(),
    listReports: (id) => db.prepare('SELECT puntoId,nombre,zona,estado,fecha,foto FROM reports WHERE user_id=? ORDER BY id DESC').all(id),
    listFavorites: (id) => db.prepare('SELECT zona FROM favorites WHERE user_id=? ORDER BY zona').all(id).map(({ zona }) => zona),
    setFavorite(id, zona, enabled) {
      if (enabled) db.prepare('INSERT OR IGNORE INTO favorites VALUES(?,?)').run(id, zona);
      else db.prepare('DELETE FROM favorites WHERE user_id=? AND zona=?').run(id, zona);
    },
  };
}

export function createApp({ databasePath = resolve('data/abasto.sqlite'),
  allowedOrigins = ['http://localhost:8088', 'http://127.0.0.1:8088'],
  store, authLimit = 30, clock = () => Date.now(), adminEmails = [] } = {}) {
  const data = store ?? sqliteStore(databasePath);
  const limits = new Map();
  // Roles: los administradores se definen en el servidor (ABASTO_ADMIN_EMAILS)
  // para que nadie pueda concederse permisos desde la app.
  const admins = new Set(adminEmails.map((e) => e.trim().toLowerCase()).filter(Boolean));
  const withRole = (user) => ({ id: user.id, nombre: user.nombre, email: user.email,
    rol: admins.has(user.email) ? 'administrador' : 'ciudadano' });
  const requireAdmin = (user) => {
    if (user.rol !== 'administrador') throw new ApiError(403, 'Solo un administrador puede ver esto.');
  };


  function limited(key, max, period) {
    const time = clock();
    for (const [id, bucket] of limits) if (bucket.until <= time) limits.delete(id);
    const bucket = limits.get(key) ?? { count: 0, until: time + period };
    if (++bucket.count > max) throw new ApiError(429, 'Demasiados intentos. Espera unos minutos.');
    limits.set(key, bucket);
  }
  async function userFor(req) {
    const token = /^Bearer ([a-f0-9]{64})$/.exec(req.headers.authorization ?? '')?.[1];
    if (!token) throw new ApiError(401, 'Inicia sesión para continuar.');
    const user = await data.sessionUser(hash(token), clock());
    if (!user) throw new ApiError(401, 'Tu sesión expiró. Vuelve a iniciar sesión.');
    return withRole(user);
  }
  async function session(user) {
    const token = randomBytes(32).toString('hex');
    await data.createSession(hash(token), user.id, clock() + 7 * 86400000, clock());
    return { token, usuario: withRole(user) };
  }
  async function bodyOf(req) {
    if (!(req.headers['content-type'] ?? '').toLowerCase().startsWith('application/json')) {
      throw new ApiError(415, 'Envía los datos como JSON.');
    }
    let size = 0;
    const chunks = [];
    for await (const chunk of req) {
      size += chunk.length;
      if (size > 16384) throw new ApiError(413, 'La solicitud es demasiado grande.');
      chunks.push(chunk);
    }
    try {
      const value = JSON.parse(Buffer.concat(chunks).toString('utf8'));
      if (!value || typeof value !== 'object' || Array.isArray(value)) throw new Error();
      return value;
    } catch { throw new ApiError(400, 'JSON no válido.'); }
  }
  const server = createServer(async (req, res) => {
    const requestId = randomBytes(8).toString('hex');
    const respond = (status, value) => {
      res.writeHead(status, { 'Content-Type': 'application/json; charset=utf-8',
        'Cache-Control': 'no-store', 'X-Content-Type-Options': 'nosniff', 'X-Request-Id': requestId });
      res.end(JSON.stringify(value));
    };
    try {
      const origin = req.headers.origin;
      if (origin) {
        if (!allowedOrigins.includes(origin)) throw new ApiError(403, 'Origen no autorizado.');
        res.setHeader('Access-Control-Allow-Origin', origin);
        res.setHeader('Vary', 'Origin');
      }
      if (req.method === 'OPTIONS') {
        res.setHeader('Access-Control-Allow-Methods', 'GET,POST,PUT,DELETE,OPTIONS');
        res.setHeader('Access-Control-Allow-Headers', 'Content-Type,Authorization');
        res.writeHead(204); res.end(); return;
      }
      const path = new URL(req.url, 'http://localhost').pathname;
      const method = req.method;
      if (path === '/health' && method === 'GET') {
        await data.check(); respond(200, { data: { status: 'ok', version: '0.1.0', storage: store ? 'firestore' : 'sqlite' } }); return;
      }
      if (path === '/api/auth/register' && method === 'POST') {
        limited(`auth:${req.socket.remoteAddress}`, authLimit, 15 * 60000);
        const body = await bodyOf(req);
        const nombre = required(body.nombre, 'Nombre', 2, 80);
        const email = required(body.email, 'Correo', 5, 254).toLowerCase();
        if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) throw new ApiError(422, 'Correo no válido.');
        const password = required(body.password, 'Contraseña', 10, 128);
        const salt = randomBytes(16).toString('hex');
        const passwordHash = (await derive(password, salt, 64)).toString('hex');
        const id = await data.createUser({ nombre, email, password_hash: passwordHash, salt, created_at: now() });
        if (id === null) throw new ApiError(409, 'Este correo ya tiene una cuenta. Inicia sesión.');
        respond(201, { data: await session({ id, nombre, email }) }); return;
      }
      if (path === '/api/auth/login' && method === 'POST') {
        limited(`auth:${req.socket.remoteAddress}`, authLimit, 15 * 60000);
        const body = await bodyOf(req);
        const email = required(body.email, 'Correo', 5, 254).toLowerCase();
        const password = required(body.password, 'Contraseña', 1, 128);
        const user = await data.findUser(email);
        const candidate = await derive(password, user?.salt ?? '00000000000000000000000000000000', 64);
        if (!user || !timingSafeEqual(candidate, Buffer.from(user.password_hash, 'hex'))) {
          throw new ApiError(401, 'Correo o contraseña incorrectos.');
        }
        respond(200, { data: await session(user) }); return;
      }
      if (path === '/api/auth/me' && method === 'GET') { respond(200, { data: await userFor(req) }); return; }
      if (path === '/api/auth/logout' && method === 'POST') {
        await userFor(req);
        await data.deleteSession(hash(req.headers.authorization.slice(7)));
        respond(200, { data: { ok: true } }); return;
      }
      // Cambiar la contraseña: pide la actual, cierra todas las sesiones
      // (también las de otros dispositivos) y devuelve una sesión nueva.
      if (path === '/api/auth/password' && method === 'POST') {
        const user = await userFor(req);
        limited(`password:${user.id}`, authLimit, 15 * 60000);
        const body = await bodyOf(req);
        const actual = required(body.actual, 'Contraseña actual', 1, 128);
        const nueva = required(body.nueva, 'Contraseña nueva', 10, 128);
        if (actual === nueva) throw new ApiError(422, 'La contraseña nueva debe ser distinta de la actual.');
        const stored = await data.findUser(user.email);
        const candidate = await derive(actual, stored.salt, 64);
        if (!timingSafeEqual(candidate, Buffer.from(stored.password_hash, 'hex'))) {
          throw new ApiError(401, 'La contraseña actual no es correcta.');
        }
        const salt = randomBytes(16).toString('hex');
        const passwordHash = (await derive(nueva, salt, 64)).toString('hex');
        await data.updatePassword(user.id, passwordHash, salt);
        await data.deleteUserSessions(user.id);
        respond(200, { data: await session(user) }); return;
      }
      // Cerrar la sesión en todos los dispositivos.
      if (path === '/api/auth/logout-all' && method === 'POST') {
        const user = await userFor(req);
        await data.deleteUserSessions(user.id);
        respond(200, { data: { ok: true } }); return;
      }
      if (path === '/api/points' && method === 'GET') {
        const points = await data.listPoints();
        respond(200, { data: points }); return;
      }
      if (path === '/api/points' && method === 'POST') {
        const user = await userFor(req);
        limited(`write:${user.id}`, 60, 60000);
        const p = pointInput(await bodyOf(req));
        respond(201, { data: await data.createPoint({ ...p, propietarioId: user.id, ultimaActualizacion: now() }) }); return;
      }
      const match = /^\/api\/points\/([1-9]\d{0,8})(\/reports)?$/.exec(path);
      if (match) {
        const id = Number(match[1]);
        if (!match[2] && method === 'GET') { respond(200, { data: requiredPoint(await data.getPoint(id)) }); return; }
        const user = await userFor(req);
        limited(`write:${user.id}`, 60, 60000);
        if (match[2] && method === 'POST') {
          const body = await bodyOf(req);
          const estado = member(body.estado, ESTADOS, 'Estado');
          const foto = fotoInput(body.foto);
          const point = await data.changePoint(id, { estado, ultimaActualizacion: now() }, { reporter: user.id, reporterName: user.nombre, foto });
          respond(201, { data: point }); return;
        }
        if (!match[2] && method === 'PUT') {
          const { estado, ...fields } = pointInput(await bodyOf(req));
          const owner = user.rol === 'administrador' ? undefined : user.id;
          respond(200, { data: await data.changePoint(id, fields, { owner }) }); return;
        }
        if (!match[2] && method === 'DELETE') {
          await data.changePoint(id, { deleted_at: now() }, { owner: user.rol === 'administrador' ? undefined : user.id });
          respond(200, { data: { ok: true } }); return;
        }
      }
      if (path === '/api/admin/reports' && method === 'GET') {
        const user = await userFor(req);
        requireAdmin(user);
        respond(200, { data: await data.listAllReports() }); return;
      }
      if (path === '/api/reports' && method === 'GET') {
        const user = await userFor(req);
        respond(200, { data: await data.listReports(user.id) }); return;
      }
      if (path === '/api/favorites') {
        const user = await userFor(req);
        if (method === 'GET') {
          respond(200, { data: await data.listFavorites(user.id) }); return;
        }
        if (method === 'PUT' || method === 'DELETE') {
          const zona = member((await bodyOf(req)).zona, ZONAS, 'Zona');
          await data.setFavorite(user.id, zona, method === 'PUT');
          respond(200, { data: { ok: true } }); return;
        }
      }
      throw new ApiError(404, 'Ruta no encontrada.');
    } catch (error) {
      if (!(error instanceof ApiError)) console.error(JSON.stringify({ requestId, error: error.message }));
      if (!res.headersSent) respond(error.status ?? 500, { error: { message: error.status ? error.message : 'Error del servicio. Intenta de nuevo.', requestId } });
      else res.end();
    }
  });
  server.requestTimeout = 15000;
  server.headersTimeout = 10000;
  server.on('close', () => data.close?.());
  return server;
}

if (process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  const root = dirname(fileURLToPath(import.meta.url));
  const port = Number(process.env.PORT ?? 8089);
  const driver = process.env.ABASTO_STORAGE ?? 'sqlite';
  if (!['sqlite', 'firestore'].includes(driver)) throw new Error('ABASTO_STORAGE debe ser sqlite o firestore.');
  const store = driver === 'firestore' ? await openFirestoreStore({ requiredPoint, verifyOwner }) : undefined;
  if (store) await store.check();
  const server = createApp({ store, databasePath: process.env.ABASTO_DB ?? resolve(root, 'data/abasto.sqlite'),
    allowedOrigins: (process.env.ABASTO_ALLOWED_ORIGINS ?? 'http://localhost:8088,http://127.0.0.1:8088').split(','),
    adminEmails: (process.env.ABASTO_ADMIN_EMAILS ?? '').split(',') });
  server.listen(port, process.env.HOST ?? '127.0.0.1', () => console.log(`AbastoZona API: http://${process.env.HOST ?? '127.0.0.1'}:${server.address().port}`));
  for (const signal of ['SIGINT', 'SIGTERM']) process.on(signal, () => server.close());
}
