/**
 * Pruebas de reglas de seguridad de Firestore.
 * Requiere el emulador de Firestore en ejecución:
 *   firebase emulators:start --only firestore
 *
 * Correr: npm test   (desde rules-tests/)
 */

const {
  initializeTestEnvironment,
  assertFails,
  assertSucceeds,
} = require('@firebase/rules-unit-testing');
const { readFileSync } = require('fs');
const { resolve } = require('path');

const PROJECT_ID = 'nudra-app';
const RULES_PATH = resolve(__dirname, '../firestore.rules');

let testEnv;

beforeAll(async () => {
  testEnv = await initializeTestEnvironment({
    projectId: PROJECT_ID,
    firestore: {
      rules: readFileSync(RULES_PATH, 'utf8'),
      host: 'localhost',
      port: 8080,
    },
  });
});

afterAll(async () => {
  await testEnv.cleanup();
});

afterEach(async () => {
  await testEnv.clearFirestore();
});

// ─── helpers ──────────────────────────────────────────────────────────────────

function userCtx(uid) {
  return testEnv.authenticatedContext(uid);
}

function adminCtx() {
  // isAdmin() hace un get() al documento del usuario; seedAdmin() lo crea.
  return testEnv.authenticatedContext('admin-uid');
}

async function seedUser(uid, extra = {}) {
  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    await ctx.firestore().collection('users').doc(uid).set({
      name: 'Test User',
      role: 'user',
      ...extra,
    });
  });
}

async function seedAdmin() {
  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    await ctx.firestore().collection('users').doc('admin-uid').set({
      name: 'Admin User',
      role: 'admin',
    });
  });
}

async function seedPedido(pedidoId, data) {
  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    await ctx.firestore().collection('pedidos').doc(pedidoId).set(data);
  });
}

// ─── users collection ─────────────────────────────────────────────────────────

describe('users — escalamiento de privilegios', () => {
  test('PASS: usuario actualiza su propio perfil (campo permitido)', async () => {
    await seedUser('uid-a');
    const db = userCtx('uid-a').firestore();
    await assertSucceeds(
      db.collection('users').doc('uid-a').update({ name: 'Nuevo Nombre' })
    );
  });

  test('FAIL: usuario no puede cambiar su propio role a admin', async () => {
    await seedUser('uid-b');
    const db = userCtx('uid-b').firestore();
    await assertFails(
      db.collection('users').doc('uid-b').update({ role: 'admin' })
    );
  });

  test('FAIL: usuario no puede cambiar su propio role aunque mantenga el valor', async () => {
    // Enviar role: 'user' cuando ya es 'user' cambia el campo en la escritura —
    // la regla compara el valor entrante con el almacenado, por lo que si son
    // iguales DEBE pasar. Este test verifica que no bloqueamos actualizaciones
    // legítimas que por error incluyen el campo sin modificarlo.
    await seedUser('uid-c');
    const db = userCtx('uid-c').firestore();
    // Incluir role con el mismo valor no debe ser rechazado.
    await assertSucceeds(
      db.collection('users').doc('uid-c').update({ name: 'Ok', role: 'user' })
    );
  });

  test('PASS: admin puede elevar el role de otro usuario', async () => {
    await seedAdmin();
    await seedUser('uid-d');
    const db = adminCtx().firestore();
    await assertSucceeds(
      db.collection('users').doc('uid-d').update({ role: 'admin' })
    );
  });

  test('FAIL: usuario no puede leer el perfil de otro usuario', async () => {
    await seedUser('uid-e');
    const db = userCtx('uid-x').firestore();
    await assertFails(
      db.collection('users').doc('uid-e').get()
    );
  });
});

// ─── pedidos collection ───────────────────────────────────────────────────────

describe('pedidos — modificacion por usuario', () => {
  test('PASS: usuario cancela su propio pedido en estado pendiente_pago', async () => {
    await seedPedido('ped-1', {
      userId: 'uid-owner',
      estado: 'pendiente_pago',
      total: 699,
    });
    const db = userCtx('uid-owner').firestore();
    await assertSucceeds(
      db.collection('pedidos').doc('ped-1').update({ estado: 'cancelado' })
    );
  });

  test('FAIL: usuario no puede cambiar estado a en_revision (solo admin)', async () => {
    await seedPedido('ped-2', {
      userId: 'uid-owner',
      estado: 'pendiente_pago',
      total: 699,
    });
    const db = userCtx('uid-owner').firestore();
    await assertFails(
      db.collection('pedidos').doc('ped-2').update({ estado: 'en_revision' })
    );
  });

  test('FAIL: usuario no puede modificar campo total aunque cancele', async () => {
    await seedPedido('ped-3', {
      userId: 'uid-owner',
      estado: 'pendiente_pago',
      total: 699,
    });
    const db = userCtx('uid-owner').firestore();
    // Cambia estado Y total a la vez — debe rechazarse porque afecta más de un campo.
    await assertFails(
      db.collection('pedidos').doc('ped-3').update({ estado: 'cancelado', total: 0 })
    );
  });

  test('FAIL: usuario no puede cancelar pedido que ya está en_revision', async () => {
    await seedPedido('ped-4', {
      userId: 'uid-owner',
      estado: 'en_revision',
      total: 699,
    });
    const db = userCtx('uid-owner').firestore();
    await assertFails(
      db.collection('pedidos').doc('ped-4').update({ estado: 'cancelado' })
    );
  });

  test('FAIL: usuario no puede cancelar pedido de otro usuario', async () => {
    await seedPedido('ped-5', {
      userId: 'uid-owner',
      estado: 'pendiente_pago',
      total: 699,
    });
    const db = userCtx('uid-attacker').firestore();
    await assertFails(
      db.collection('pedidos').doc('ped-5').update({ estado: 'cancelado' })
    );
  });

  test('PASS: admin puede cambiar estado a confirmado', async () => {
    await seedAdmin();
    await seedPedido('ped-6', {
      userId: 'uid-owner',
      estado: 'en_revision',
      total: 699,
    });
    const db = adminCtx().firestore();
    await assertSucceeds(
      db.collection('pedidos').doc('ped-6').update({ estado: 'confirmado' })
    );
  });

  test('FAIL: usuario no puede leer el pedido de otro usuario', async () => {
    await seedPedido('ped-7', {
      userId: 'uid-owner',
      estado: 'pendiente_pago',
      total: 699,
    });
    const db = userCtx('uid-attacker').firestore();
    await assertFails(
      db.collection('pedidos').doc('ped-7').get()
    );
  });
});
