import { createHash } from 'node:crypto';

export async function openFirestoreStore({ requiredPoint, verifyOwner }) {
  const projectId = process.env.FIREBASE_PROJECT_ID;
  if (!projectId) throw new Error('Configura FIREBASE_PROJECT_ID para usar Firestore.');
  const { initializeApp, applicationDefault } = await import('firebase-admin/app');
  const { getFirestore, Timestamp } = await import('firebase-admin/firestore');
  const app = initializeApp({ projectId, credential: applicationDefault() });
  const db = getFirestore(app);
  const root = db.collection('abastozona').doc('comunidad');
  const users = root.collection('users');
  const emails = root.collection('emails');
  const sessions = root.collection('sessions');
  const points = root.collection('points');
  const reports = root.collection('report_histories');
  const favoriteZones = root.collection('favorite_zones');
  const counters = root.collection('counters');
  const emailRef = (email) => emails.doc(createHash('sha256').update(email).digest('hex'));
  const userRef = (id) => users.doc(String(id));
  const pointRef = (id) => points.doc(String(id));
  const userReports = (id) => reports.doc(String(id)).collection('entries');
  const userFavorites = (id) => favoriteZones.doc(String(id)).collection('entries');

  async function nextId(transaction, name) {
    const ref = counters.doc(name);
    const id = ((await transaction.get(ref)).data()?.value ?? 0) + 1;
    if (id > 999999999) throw new Error('Se alcanzó el límite de identificadores.');
    transaction.set(ref, { value: id });
    return id;
  }

  function publicPoint(point) {
    if (!point || point.deleted_at) return null;
    const { deleted_at, ...fields } = point;
    return fields;
  }

  return {
    check: () => root.get(),
    async findUser(email) {
      const index = (await emailRef(email).get()).data();
      return index ? (await userRef(index.id).get()).data() : undefined;
    },
    createUser(user) {
      return db.runTransaction(async (transaction) => {
        const index = emailRef(user.email);
        if ((await transaction.get(index)).exists) return null;
        const id = await nextId(transaction, 'users');
        transaction.create(userRef(id), { ...user, id });
        transaction.create(index, { id });
        return id;
      });
    },
    async sessionUser(token, clock) {
      const session = (await sessions.doc(token).get()).data();
      if (!session || session.expires_at.toMillis() <= clock) return null;
      const user = (await userRef(session.user_id).get()).data();
      return user ? { id: user.id, nombre: user.nombre, email: user.email } : null;
    },
    createSession: (token, id, expiry) =>
      sessions.doc(token).create({ user_id: id, expires_at: Timestamp.fromMillis(expiry) }),
    deleteSession: (token) => sessions.doc(token).delete(),
    async deleteUserSessions(id) {
      const found = await sessions.where('user_id', '==', id).get();
      const batch = db.batch();
      found.forEach((doc) => batch.delete(doc.ref));
      await batch.commit();
    },
    updatePassword: (id, password_hash, salt) => userRef(id).update({ password_hash, salt }),
    async getPoint(id) {
      return publicPoint((await pointRef(id).get()).data());
    },
    async listPoints() {
      const snapshot = await points.where('deleted_at', '==', null).get();
      return snapshot.docs.map((doc) => publicPoint(doc.data())).sort((a, b) => b.id - a.id);
    },
    createPoint(point) {
      return db.runTransaction(async (transaction) => {
        const id = await nextId(transaction, 'points');
        const result = { ...point, id };
        transaction.create(pointRef(id), { ...result, deleted_at: null });
        return result;
      });
    },
    changePoint(id, fields, { owner, reporter, reporterName = '', foto = '' }) {
      return db.runTransaction(async (transaction) => {
        const ref = pointRef(id);
        const point = requiredPoint(publicPoint((await transaction.get(ref)).data()));
        verifyOwner(point, owner);
        if (reporter !== undefined) {
          transaction.create(userReports(reporter).doc(), {
            puntoId: id, nombre: point.nombre, zona: point.zona,
            estado: fields.estado, fecha: fields.ultimaActualizacion, autor: reporterName, foto,
          });
        }
        transaction.update(ref, fields);
        return publicPoint({ ...point, ...fields });
      });
    },
    async listAllReports() {
      // Las entradas de historial viven en report_histories/{usuario}/entries.
      const snapshot = await db.collectionGroup('entries').get();
      return snapshot.docs
        .filter((doc) => doc.ref.parent.parent?.parent?.id === 'report_histories')
        .map((doc) => ({ autor: '', ...doc.data() }))
        .sort((a, b) => b.fecha.localeCompare(a.fecha))
        .slice(0, 500);
    },
    async listReports(id) {
      const snapshot = await userReports(id).orderBy('fecha', 'desc').get();
      return snapshot.docs.map((doc) => doc.data());
    },
    async listFavorites(id) {
      const snapshot = await userFavorites(id).orderBy('zona').get();
      return snapshot.docs.map((doc) => doc.data().zona);
    },
    setFavorite(id, zona, enabled) {
      const ref = userFavorites(id).doc(zona);
      return enabled ? ref.set({ zona }) : ref.delete();
    },
  };
}
