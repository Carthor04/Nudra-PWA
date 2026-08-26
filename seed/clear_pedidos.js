/**
 * clear_pedidos.js
 * Elimina todos los pedidos de prueba de Firestore.
 *
 * Uso:
 *   node clear_pedidos.js
 */

const admin = require('firebase-admin');
const serviceAccount = require('./serviceAccountKey.json');

admin.initializeApp({ credential: admin.credential.cert(serviceAccount) });
const db = admin.firestore();

async function clearPedidos() {
  console.log('\n🗑️  Limpiando colección pedidos...');
  const snapshot = await db.collection('pedidos').get();
  if (snapshot.empty) {
    console.log('   No hay pedidos que eliminar.\n');
    process.exit(0);
  }
  const batch = db.batch();
  snapshot.docs.forEach(doc => batch.delete(doc.ref));
  await batch.commit();
  console.log(`   ✅ ${snapshot.size} pedidos eliminados.\n`);
  process.exit(0);
}

clearPedidos().catch(err => {
  console.error('❌ Error:', err);
  process.exit(1);
});
