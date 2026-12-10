import test from 'node:test';
import assert from 'node:assert/strict';
import { mkdtempSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { DatabaseSync } from 'node:sqlite';
import { createApp } from './server.mjs';

async function start(options = {}) {
  const app = createApp({ databasePath: ':memory:', ...options });
  await new Promise((resolve) => app.listen(0, '127.0.0.1', resolve));
  const base = `http://127.0.0.1:${app.address().port}`;
  return { app, request: async (path, { method = 'GET', body, token, origin } = {}) => {
    const response = await fetch(`${base}${path}`, { method,
      headers: { ...(body === undefined ? {} : { 'Content-Type': 'application/json' }),
        ...(token ? { Authorization: `Bearer ${token}` } : {}), ...(origin ? { Origin: origin } : {}) },
      ...(body === undefined ? {} : { body: JSON.stringify(body) }) });
    const value = response.status === 204 ? null : await response.json();
    return { status: response.status, ...value, headers: response.headers };
  } };
}
const close = (app) => new Promise((resolve, reject) => app.close((error) => error ? reject(error) : resolve()));
const account = (email) => ({ nombre: 'Vecino de prueba', email, password: 'ClaveDePrueba2026!' });
const point = { nombre: 'Punto de integración', zona: 'Centro', tipoInsumo: 'Agua',
  estado: 'Disponible', precio: 15, horario: '08:00 – 18:00', direccion: 'Dirección de prueba 123', telefono: '70000000' };

test('Dos usuarios comparten catálogo, con propiedad, historial y persistencia tras reinicio', async (t) => {
  const directory = mkdtempSync(join(tmpdir(), 'abasto-api-'));
  const databasePath = join(directory, 'test.sqlite');
  let service = await start({ databasePath });
  t.after(async () => { await close(service.app); rmSync(directory, { recursive: true, force: true }); });
  let request = service.request;
  assert.equal((await request('/health')).status, 200);
  assert.deepEqual((await request('/api/points')).data, [], 'El servicio real no carga datos ficticios');
  assert.equal((await request('/api/points', { method: 'POST', body: point })).status, 401);
  const first = await request('/api/auth/register', { method: 'POST', body: account('owner@example.test') });
  assert.equal(first.status, 201);
  const owner = first.data.token;
  assert.equal((await request('/api/auth/register', { method: 'POST', body: account('owner@example.test') })).status, 409);
  assert.equal((await request('/api/auth/login', { method: 'POST', body: { email: 'owner@example.test', password: 'incorrecta' } })).status, 401);
  const second = await request('/api/auth/register', { method: 'POST', body: account('neighbor@example.test') });
  const neighbor = second.data.token;
  const created = await request('/api/points', { method: 'POST', token: owner, body: point });
  assert.equal(created.status, 201);
  const id = created.data.id;
  assert.equal((await request('/api/points')).data[0].nombre, point.nombre);
  assert.equal((await request(`/api/points/${id}`, { method: 'PUT', token: neighbor, body: point })).status, 403);
  assert.equal((await request(`/api/points/${id}`, { method: 'DELETE', token: neighbor })).status, 403);
  const edit = await request(`/api/points/${id}`, { method: 'PUT', token: owner, body: { ...point, nombre: 'Nombre editado', estado: 'Agotado' } });
  assert.equal(edit.data.nombre, 'Nombre editado');
  assert.equal(edit.data.estado, 'Disponible', 'Editar datos no evita el historial de disponibilidad');
  assert.equal((await request(`/api/points/${id}/reports`, { method: 'POST', token: neighbor, body: { estado: 'Poco stock' } })).status, 201);
  assert.equal((await request('/api/points')).data[0].estado, 'Poco stock');
  assert.equal((await request('/api/reports', { token: neighbor })).data.length, 1);
  assert.deepEqual((await request('/api/reports', { token: owner })).data, []);
  await request('/api/favorites', { method: 'PUT', token: neighbor, body: { zona: 'Centro' } });
  await request('/api/favorites', { method: 'PUT', token: neighbor, body: { zona: 'Centro' } });
  assert.deepEqual((await request('/api/favorites', { token: neighbor })).data, ['Centro']);
  assert.deepEqual((await request('/api/favorites', { token: owner })).data, []);
  // Forzar un fallo en la segunda escritura comprueba el rollback de la primera.
  const external = new DatabaseSync(databasePath);
  external.exec("CREATE TRIGGER reject_report BEFORE INSERT ON reports BEGIN SELECT RAISE(ABORT, 'forced test failure'); END;");
  const failed = await request(`/api/points/${id}/reports`, { method: 'POST', token: neighbor, body: { estado: 'Agotado' } });
  assert.equal(failed.status, 500);
  assert.equal((await request('/api/points')).data[0].estado, 'Poco stock');
  assert.equal((await request('/api/reports', { token: neighbor })).data.length, 1);
  external.exec('DROP TRIGGER reject_report'); external.close();
  await close(service.app);
  service = await start({ databasePath }); request = service.request;
  assert.equal((await request('/api/points')).data[0].nombre, 'Nombre editado');
  assert.equal((await request('/api/reports', { token: neighbor })).data.length, 1);
  assert.deepEqual((await request('/api/favorites', { token: neighbor })).data, ['Centro']);
  assert.equal((await request(`/api/points/${id}`, { method: 'DELETE', token: owner })).status, 200);
  assert.deepEqual((await request('/api/points')).data, []);
  assert.equal((await request('/api/reports', { token: neighbor })).data.length, 1, 'Retirar un punto conserva el historial');
  assert.equal((await request(`/api/points/${id}`)).status, 404);
  await request('/api/auth/logout', { method: 'POST', token: neighbor });
  assert.equal((await request('/api/auth/me', { token: neighbor })).status, 401);
  const login = await request('/api/auth/login', { method: 'POST', body: account('neighbor@example.test') });
  assert.equal(login.status, 200);
  const storage = new DatabaseSync(databasePath);
  assert.notEqual(storage.prepare('SELECT password_hash FROM users LIMIT 1').get().password_hash, account('').password);
  assert.notEqual(storage.prepare('SELECT token_hash FROM sessions LIMIT 1').get().token_hash, owner);
  storage.close();
});

test('Valida entradas, CORS y expiración de sesión', async (t) => {
  let clock = Date.now();
  const { app, request } = await start({ clock: () => clock }); t.after(() => close(app));
  assert.equal((await request('/health', { origin: 'https://untrusted.example' })).status, 403);
  const preflight = await request('/api/points', { method: 'OPTIONS', origin: 'http://localhost:8088' });
  assert.equal(preflight.status, 204);
  assert.equal(preflight.headers.get('access-control-allow-origin'), 'http://localhost:8088');
  assert.equal((await request('/api/auth/register', { method: 'POST', body: account('invalid') })).status, 422);
  const token = (await request('/api/auth/register', { method: 'POST', body: account('test@example.test') })).data.token;
  for (const invalid of [{ precio: -1 }, { precio: '20' }, { zona: 'Otra' }, { telefono: 'abc' }, { nombre: 'a' }]) {
    assert.equal((await request('/api/points', { method: 'POST', token, body: { ...point, ...invalid } })).status, 422);
  }
  assert.deepEqual((await request('/api/points')).data, []);
  clock += 8 * 86400000;
  assert.equal((await request('/api/auth/me', { token })).status, 401);
});

test('Limita intentos de autenticación', async (t) => {
  const { app, request } = await start({ authLimit: 2 }); t.after(() => close(app));
  for (let i = 0; i < 2; i++) await request('/api/auth/login', { method: 'POST', body: { email: 'none@example.test', password: 'incorrecta' } });
  assert.equal((await request('/api/auth/login', { method: 'POST', body: account('none@example.test') })).status, 429);
});

test('Roles: el administrador modera cualquier punto y ve todos los reportes', async (t) => {
  const { app, request } = await start({ adminEmails: ['Admin@Example.test'] }); t.after(() => close(app));
  const admin = await request('/api/auth/register', { method: 'POST', body: account('admin@example.test') });
  assert.equal(admin.data.usuario.rol, 'administrador');
  const vecino = await request('/api/auth/register', { method: 'POST', body: account('vecino@example.test') });
  assert.equal(vecino.data.usuario.rol, 'ciudadano');
  assert.equal((await request('/api/auth/me', { token: admin.data.token })).data.rol, 'administrador');
  const id = (await request('/api/points', { method: 'POST', token: vecino.data.token, body: point })).data.id;
  await request(`/api/points/${id}/reports`, { method: 'POST', token: vecino.data.token, body: { estado: 'Agotado' } });
  assert.equal((await request('/api/admin/reports', { token: vecino.data.token })).status, 403);
  const todos = await request('/api/admin/reports', { token: admin.data.token });
  assert.equal(todos.data.length, 1);
  assert.equal(todos.data[0].autor, 'Vecino de prueba');
  const edit = await request(`/api/points/${id}`, { method: 'PUT', token: admin.data.token, body: { ...point, nombre: 'Moderado' } });
  assert.equal(edit.data.nombre, 'Moderado');
  assert.equal((await request(`/api/points/${id}`, { method: 'DELETE', token: admin.data.token })).status, 200);
});

test('Cambiar contraseña y cerrar sesión en todos los dispositivos', async (t) => {
  const { app, request } = await start(); t.after(() => close(app));
  const cuenta = account('clave@example.test');
  const celular = (await request('/api/auth/register', { method: 'POST', body: cuenta })).data.token;
  const laptop = (await request('/api/auth/login', { method: 'POST', body: cuenta })).data.token;
  const mala = await request('/api/auth/password', { method: 'POST', token: celular, body: { actual: 'otra', nueva: 'NuevaClave2026!' } });
  assert.equal(mala.status, 401);
  const corta = await request('/api/auth/password', { method: 'POST', token: celular, body: { actual: cuenta.password, nueva: 'corta' } });
  assert.equal(corta.status, 422);
  const ok = await request('/api/auth/password', { method: 'POST', token: celular, body: { actual: cuenta.password, nueva: 'NuevaClave2026!' } });
  assert.equal(ok.status, 200);
  assert.equal((await request('/api/auth/me', { token: laptop })).status, 401);
  assert.equal((await request('/api/auth/me', { token: celular })).status, 401);
  assert.equal((await request('/api/auth/me', { token: ok.data.token })).status, 200);
  assert.equal((await request('/api/auth/login', { method: 'POST', body: cuenta })).status, 401);
  const nueva = { ...cuenta, password: 'NuevaClave2026!' };
  const a = (await request('/api/auth/login', { method: 'POST', body: nueva })).data.token;
  const b = (await request('/api/auth/login', { method: 'POST', body: nueva })).data.token;
  assert.equal((await request('/api/auth/logout-all', { method: 'POST', token: a })).status, 200);
  assert.equal((await request('/api/auth/me', { token: b })).status, 401);
});

test('Foto de evidencia: acepta solo imágenes de Cloudinary y la guarda con el reporte', async (t) => {
  const directory = mkdtempSync(join(tmpdir(), 'abasto-foto-'));
  const databasePath = join(directory, 'old.sqlite');
  // Base creada antes de la foto: la tabla reports no tiene la columna.
  const old = new DatabaseSync(databasePath);
  old.exec(`CREATE TABLE users (id INTEGER PRIMARY KEY AUTOINCREMENT, nombre TEXT NOT NULL, email TEXT NOT NULL UNIQUE,
      password_hash TEXT NOT NULL, salt TEXT NOT NULL, created_at TEXT NOT NULL);
    CREATE TABLE reports (id INTEGER PRIMARY KEY AUTOINCREMENT, user_id INTEGER NOT NULL REFERENCES users(id),
      puntoId INTEGER NOT NULL, nombre TEXT NOT NULL, zona TEXT NOT NULL, estado TEXT NOT NULL, fecha TEXT NOT NULL);`);
  old.close();
  const { app, request } = await start({ databasePath });
  t.after(async () => { await close(app); rmSync(directory, { recursive: true, force: true }); });
  const token = (await request('/api/auth/register', { method: 'POST', body: account('foto@example.test') })).data.token;
  const id = (await request('/api/points', { method: 'POST', token, body: point })).data.id;
  const foto = 'https://res.cloudinary.com/demo/image/upload/v1/abastozona/reportes/fila.jpg';
  const ajena = await request(`/api/points/${id}/reports`, { method: 'POST', token, body: { estado: 'Agotado', foto: 'https://ejemplo.test/x.jpg' } });
  assert.equal(ajena.status, 422);
  assert.deepEqual((await request('/api/reports', { token })).data, [], 'Un reporte rechazado no deja historial');
  assert.equal((await request(`/api/points/${id}/reports`, { method: 'POST', token, body: { estado: 'Agotado', foto } })).status, 201);
  assert.equal((await request(`/api/points/${id}/reports`, { method: 'POST', token, body: { estado: 'Disponible' } })).status, 201);
  const historial = (await request('/api/reports', { token })).data;
  assert.deepEqual(historial.map((r) => r.foto), ['', foto]);
});
