/**
 * limpiar_db.js — Limpieza de base de datos pre-lanzamiento Nudra
 *
 * Elimina TODOS los documentos de las colecciones de prueba:
 *   - pedidos   (órdenes de prueba)
 *   - chats     (mensajes de soporte de prueba, incluyendo subcolección messages)
 *
 * MANTIENE intacta la colección `users` y `recetas`.
 *
 * Uso: node scripts/limpiar_db.js
 */

const admin = require('firebase-admin');
const serviceAccount = require('../serviceAccountKey.json');

admin.initializeApp({
  credential: admin.credential.cert(serviceAccount),
});

const db = admin.firestore();

// ── Helpers ──────────────────────────────────────────────────────────────────

async function deleteCollection(colPath, batchSize = 100) {
  const colRef = db.collection(colPath);
  let deleted = 0;

  while (true) {
    const snap = await colRef.limit(batchSize).get();
    if (snap.empty) break;

    const batch = db.batch();
    snap.docs.forEach((doc) => batch.delete(doc.ref));
    await batch.commit();
    deleted += snap.size;
    console.log(`  ✓ ${colPath}: ${deleted} documentos eliminados...`);
  }

  return deleted;
}

async function deleteChats() {
  // chats/{userId}/messages/{messageId} — hay que borrar subcolecciones primero
  const chatsSnap = await db.collection('chats').get();
  if (chatsSnap.empty) {
    console.log('  → chats: vacío, nada que eliminar.');
    return;
  }

  let totalMsgs = 0;
  let totalChats = 0;

  for (const chatDoc of chatsSnap.docs) {
    // Borrar subcolección messages
    const msgsRef = chatDoc.ref.collection('messages');
    let msgCount = 0;
    while (true) {
      const snap = await msgsRef.limit(100).get();
      if (snap.empty) break;
      const batch = db.batch();
      snap.docs.forEach((d) => batch.delete(d.ref));
      await batch.commit();
      msgCount += snap.size;
    }
    totalMsgs += msgCount;

    // Borrar el documento padre del chat
    await chatDoc.ref.delete();
    totalChats++;
  }

  console.log(`  ✓ chats: ${totalChats} chats y ${totalMsgs} mensajes eliminados.`);
}

// ── Main ─────────────────────────────────────────────────────────────────────

async function main() {
  console.log('\n🧹  Limpieza de base de datos Nudra — pre-lanzamiento\n');
  console.log('  Colecciones que se MANTIENEN: users, recetas');
  console.log('  Colecciones que se ELIMINAN:  pedidos, chats\n');

  try {
    // 1. Pedidos
    console.log('📦 Eliminando pedidos...');
    const pedidosEliminados = await deleteCollection('pedidos');
    console.log(`  → Total: ${pedidosEliminados} pedido(s) eliminado(s).\n`);

    // 2. Chats
    console.log('💬 Eliminando chats...');
    await deleteChats();
    console.log();

    console.log('✅  Base de datos limpia y lista para producción.\n');
  } catch (err) {
    console.error('❌  Error durante la limpieza:', err);
    process.exit(1);
  }

  process.exit(0);
}

main();
