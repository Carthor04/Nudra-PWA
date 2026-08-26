const admin = require('firebase-admin');
const serviceAccount = require('../serviceAccountKey.json');

admin.initializeApp({ credential: admin.credential.cert(serviceAccount) });
const db = admin.firestore();

async function main() {
  const snap = await db.collection('recetas').get();
  const recetas = snap.docs.map(doc => ({ id: doc.id, ...doc.data() }));
  console.log(JSON.stringify(recetas, null, 2));
  process.exit(0);
}
main();
