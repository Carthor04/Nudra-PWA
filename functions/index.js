// Firebase Cloud Functions — Nudra
// Requiere: firebase-admin, firebase-functions v5, stripe
// Deploy: firebase deploy --only functions
// Secret: firebase functions:secrets:set STRIPE_SECRET_KEY

const { onCall, onRequest, HttpsError } = require('firebase-functions/v2/https');
const { onDocumentUpdated, onDocumentCreated } = require('firebase-functions/v2/firestore');
const { defineSecret } = require('firebase-functions/params');
const admin = require('firebase-admin');

admin.initializeApp();

const stripeSecretKey = defineSecret('STRIPE_SECRET_KEY');

// ── Tabla de precios MXN (en centavos para Stripe) ───────────────────────────
// Formato clave: '{porciones}_{numRecetas}'
// '1_1' es el precio de prueba ($10 MXN) — solo se activa con pedidos de prueba
const PRECIOS = {
  '1_1': 1000,
  '2_3': 69900,  '2_4': 87900,  '2_5': 104900,
  '3_3': 92900,  '3_4': 116900, '3_5': 139900,
  '4_3': 114900, '4_4': 144900, '4_5': 172900,
  '5_3': 134900, '5_4': 169900, '5_5': 204900,
};

// ── crearPagoIntent ──────────────────────────────────────────────────────────
// Callable desde Flutter. Crea un PaymentIntent en Stripe y devuelve el
// clientSecret para que payment.html lo use con Stripe Elements.
exports.crearPagoIntent = onCall(
  { secrets: [stripeSecretKey], region: 'us-central1' },
  async (request) => {
    // Verificar autenticación
    if (!request.auth) {
      throw new HttpsError('unauthenticated', 'Se requiere autenticación.');
    }

    const { pedidoId } = request.data;
    if (!pedidoId || typeof pedidoId !== 'string') {
      throw new HttpsError('invalid-argument', 'pedidoId es requerido.');
    }

    // Leer el pedido de Firestore para obtener porciones y número de recetas
    const pedidoRef = admin.firestore().collection('pedidos').doc(pedidoId);
    const pedidoSnap = await pedidoRef.get();
    if (!pedidoSnap.exists) {
      throw new HttpsError('not-found', 'Pedido no encontrado.');
    }

    const pedido = pedidoSnap.data();

    // Verificar que el pedido pertenece al usuario autenticado
    if (pedido.userId !== request.auth.uid) {
      throw new HttpsError('permission-denied', 'No tienes acceso a este pedido.');
    }

    const porciones = pedido.porciones || '2';
    const numRecetas = (pedido.recetas || []).length;
    const key = `${porciones}_${numRecetas}`;
    const monto = PRECIOS[key];

    if (!monto) {
      throw new HttpsError(
        'invalid-argument',
        `Combinación de porciones/recetas no válida: ${key}`
      );
    }

    // Inicializar Stripe con la clave secreta desde Secret Manager
    const Stripe = require('stripe');
    const stripe = Stripe(stripeSecretKey.value());

    const paymentIntent = await stripe.paymentIntents.create({
      amount: monto,
      currency: 'mxn',
      automatic_payment_methods: { enabled: true },
      metadata: {
        pedidoId,
        userId: request.auth.uid,
        porciones,
        numRecetas: String(numRecetas),
      },
    });

    return { clientSecret: paymentIntent.client_secret };
  }
);

// ── crearPagoIntentHttp ──────────────────────────────────────────────────────
// Versión onRequest del callable anterior.
// Se expone en /api/crear-pago via Firebase Hosting rewrite (mismo origen)
// para evitar problemas de CORS en Flutter Web / dart2js.
exports.crearPagoIntentHttp = onRequest(
  { secrets: [stripeSecretKey], region: 'us-central1', cors: true, minInstances: 1 },
  async (req, res) => {
    if (req.method !== 'POST') {
      return res.status(405).json({ error: { message: 'Method not allowed' } });
    }

    // Verificar autenticación
    const authHeader = req.headers.authorization || '';
    if (!authHeader.startsWith('Bearer ')) {
      return res.status(401).json({ error: { message: 'Se requiere autenticación.' } });
    }
    const idToken = authHeader.slice(7);
    let uid;
    try {
      const decoded = await admin.auth().verifyIdToken(idToken);
      uid = decoded.uid;
    } catch {
      return res.status(401).json({ error: { message: 'Token inválido o expirado.' } });
    }

    const { pedidoId } = req.body;
    if (!pedidoId || typeof pedidoId !== 'string') {
      return res.status(400).json({ error: { message: 'pedidoId es requerido.' } });
    }

    try {
      const pedidoRef = admin.firestore().collection('pedidos').doc(pedidoId);
      const pedidoSnap = await pedidoRef.get();
      if (!pedidoSnap.exists) {
        return res.status(404).json({ error: { message: 'Pedido no encontrado.' } });
      }

      const pedido = pedidoSnap.data();
      if (pedido.userId !== uid) {
        return res.status(403).json({ error: { message: 'No tienes acceso a este pedido.' } });
      }

      const porciones = pedido.porciones || '2';
      const numRecetas = (pedido.recetas || []).length;
      const key = `${porciones}_${numRecetas}`;
      const monto = PRECIOS[key];

      if (!monto) {
        return res.status(400).json({
          error: { message: `Combinación no válida: ${key} (porciones=${porciones}, recetas=${numRecetas})` }
        });
      }

      const Stripe = require('stripe');
      const stripe = Stripe(stripeSecretKey.value());

      // ── Obtener o crear Stripe Customer para este usuario ──────────────────
      // Vinculamos el PaymentIntent a un Customer para que Stripe guarde la
      // tarjeta automáticamente. El Payment Element la mostrará precargada en
      // pagos futuros — el usuario no tendrá que volver a capturarla.
      const userRef  = admin.firestore().collection('users').doc(uid);
      const userSnap = await userRef.get();
      const userData = userSnap.exists ? userSnap.data() : {};

      let stripeCustomerId = userData.stripeCustomerId || null;

      if (!stripeCustomerId) {
        // Primera vez: crear Customer en Stripe y guardar el ID en Firestore
        const authUser = await admin.auth().getUser(uid);
        const customer = await stripe.customers.create({
          email:    authUser.email    || undefined,
          name:     authUser.displayName || undefined,
          metadata: { firebaseUid: uid },
        });
        stripeCustomerId = customer.id;
        await userRef.set({ stripeCustomerId }, { merge: true });
        console.log(`Stripe Customer creado: ${stripeCustomerId} para uid=${uid}`);
      }

      // setup_future_usage: 'off_session' → Stripe guarda la tarjeta al pagar.
      // En pagos futuros el Payment Element la muestra precargada.
      const paymentIntent = await stripe.paymentIntents.create({
        amount: monto,
        currency: 'mxn',
        customer: stripeCustomerId,
        setup_future_usage: 'off_session',
        automatic_payment_methods: { enabled: true },
        metadata: {
          pedidoId,
          userId: uid,
          porciones,
          numRecetas: String(numRecetas),
        },
      });

      console.log(`PaymentIntent creado: ${paymentIntent.id} monto=${monto} key=${key} customer=${stripeCustomerId}`);
      return res.status(200).json({ clientSecret: paymentIntent.client_secret });
    } catch (e) {
      console.error('crearPagoIntentHttp error:', e);
      return res.status(500).json({ error: { message: e.message || 'Error interno del servidor.' } });
    }
  }
);

// ── crearPedidoPruebaAdmin ───────────────────────────────────────────────────
// Endpoint temporal (solo para pruebas de pago). Crear un pedido de $10 MXN.
// Eliminar esta función cuando ya no sea necesaria.
// Configura TEST_ADMIN_TOKEN y TEST_USER_ID en las variables de entorno de Functions.
exports.crearPedidoPruebaAdmin = onRequest(
  { region: 'us-central1' },
  async (req, res) => {
    const adminToken = process.env.TEST_ADMIN_TOKEN;
    if (!adminToken || req.query.token !== adminToken) {
      return res.status(403).json({ error: 'Forbidden' });
    }
    const testUserId = process.env.TEST_USER_ID || '';
    if (!testUserId) {
      return res.status(500).json({ error: 'TEST_USER_ID no configurado.' });
    }
    const now = new Date();
    const monday = new Date(now);
    monday.setDate(now.getDate() - (now.getDay() || 7) + 1);
    const sunday = new Date(monday);
    sunday.setDate(monday.getDate() + 6);
    const meses = ['Ene','Feb','Mar','Abr','May','Jun','Jul','Ago','Sep','Oct','Nov','Dic'];
    const semana = `${monday.getDate()} - ${sunday.getDate()} ${meses[sunday.getMonth()]}`;

    const ref = await admin.firestore().collection('pedidos').add({
      userId: testUserId,
      porciones: '1',
      recetas: ['Pedido de prueba — $10 MXN'],
      recetasImagenes: [''],
      estado: 'pendiente_pago',
      total: 10,
      semana,
      entrega: {
        fecha: `${now.getDate()}/${now.getMonth()+1}/${now.getFullYear()}`,
        horario: '10:00 am – 2:00 pm',
        zona: 'Zona Norte, León Gto.',
      },
      fechaCreacion: admin.firestore.FieldValue.serverTimestamp(),
      esPrueba: true,
    });

    return res.status(200).send(
      `<h2>Pedido de prueba creado</h2>
       <p>ID: <b>${ref.id}</b></p>
       <p>Abre la app → Mi Kit → toca "Completar pago" → se cobrará $10 MXN.</p>`
    );
  }
);

// ── _notificarAdmins ─────────────────────────────────────────────────────────
// Helper interno: busca todos los usuarios con role=='admin' en Firestore,
// obtiene sus tokens FCM y envía la notificación a cada uno.
// Limpia automáticamente tokens expirados o inválidos.
async function _notificarAdmins({ title, body, link = '/' }) {
  const snap = await admin.firestore()
    .collection('users')
    .where('role', '==', 'admin')
    .get();

  const tokens = [];
  const refs   = [];
  snap.forEach(doc => {
    const token = doc.data().fcmToken;
    if (token) { tokens.push(token); refs.push(doc.ref); }
  });

  if (tokens.length === 0) {
    console.log('_notificarAdmins: ningún admin tiene token FCM registrado.');
    return;
  }

  const result = await admin.messaging().sendEachForMulticast({
    tokens,
    notification: { title, body },
    webpush: {
      notification: {
        icon: '/icons/Icon-192.png',
        badge: '/icons/Icon-192.png',
        requireInteraction: true,
      },
      fcmOptions: { link },
    },
  });

  // Limpiar tokens inválidos
  const cleanups = [];
  result.responses.forEach((resp, i) => {
    if (!resp.success) {
      const code = resp.error?.code;
      if (
        code === 'messaging/registration-token-not-registered' ||
        code === 'messaging/invalid-registration-token'
      ) {
        cleanups.push(refs[i].update({ fcmToken: admin.firestore.FieldValue.delete() }));
        console.warn(`Token FCM inválido eliminado para admin uid=${refs[i].id}`);
      } else {
        console.error('Error FCM admin:', resp.error);
      }
    }
  });
  if (cleanups.length) await Promise.all(cleanups);
  console.log(`_notificarAdmins: enviado a ${result.successCount}/${tokens.length} admins.`);
}

// ── notificarNuevoPedidoAdmin ────────────────────────────────────────────────
// Se dispara cuando se crea un nuevo pedido.
// Notifica a todos los admins con FCM token registrado.
exports.notificarNuevoPedidoAdmin = onDocumentCreated(
  { document: 'pedidos/{pedidoId}', region: 'us-central1' },
  async (event) => {
    const data = event.data?.data();
    if (!data) return;

    // Ignorar pedidos de prueba
    if (data.esPrueba === true) return;

    const userName  = data.userName  || 'Cliente';
    const porciones = data.porciones || '?';
    const numRecetas = (data.recetas || []).length;

    try {
      await _notificarAdmins({
        title: '🛒 Nuevo pedido recibido',
        body:  `${userName} — ${porciones} pers. · ${numRecetas} recetas`,
        link:  '/',
      });
    } catch (err) {
      console.error('notificarNuevoPedidoAdmin error:', err);
    }
  }
);

// ── notificarCambioPedido ────────────────────────────────────────────────────
// Firestore trigger: se ejecuta cuando se actualiza un pedido.
// Si cambió el estado, envía una notificación push FCM al usuario.
// ── notificarMensajeChat ─────────────────────────────────────────────────────
// Se dispara cuando se crea un mensaje en cualquier chat.
// - Admin escribe → notifica al usuario.
// - Usuario escribe → notifica a todos los admins.
exports.notificarMensajeChat = onDocumentCreated(
  { document: 'chats/{userId}/messages/{messageId}', region: 'us-central1' },
  async (event) => {
    const data = event.data?.data();
    if (!data) return;

    const isAdmin = data.isAdmin === true;
    const userId  = event.params.userId;
    const text    = data.text || '';
    const preview = text.length > 60 ? text.substring(0, 60) + '…' : (text || '…');

    if (isAdmin) {
      // Admin → Usuario: notificar al usuario dueño del chat
      const userRef  = admin.firestore().collection('users').doc(userId);
      const userSnap = await userRef.get();
      if (!userSnap.exists) return;

      const fcmToken = userSnap.data()?.fcmToken;
      if (!fcmToken) return;

      try {
        await admin.messaging().send({
          token: fcmToken,
          notification: { title: '💬 Nudra — Soporte', body: preview },
          webpush: {
            notification: {
              icon: '/icons/Icon-192.png',
              badge: '/icons/Icon-192.png',
              requireInteraction: false,
            },
            fcmOptions: { link: '/' },
          },
        });
        console.log(`Chat admin→usuario: notificado userId=${userId}`);
      } catch (err) {
        if (
          err.code === 'messaging/registration-token-not-registered' ||
          err.code === 'messaging/invalid-registration-token'
        ) {
          await userRef.update({ fcmToken: admin.firestore.FieldValue.delete() });
        } else {
          console.error('Error notificando chat al usuario:', err);
        }
      }
    } else {
      // Usuario → Admin: notificar a todos los admins
      // Obtener nombre del usuario para el body
      let nombreUsuario = data.senderName || 'Cliente';
      try {
        const userSnap = await admin.firestore().collection('users').doc(userId).get();
        if (userSnap.exists) {
          nombreUsuario = userSnap.data()?.name || nombreUsuario;
        }
      } catch (_) {}

      try {
        await _notificarAdmins({
          title: `💬 Soporte — ${nombreUsuario}`,
          body:  preview,
          link:  '/',
        });
      } catch (err) {
        console.error('notificarMensajeChat (usuario→admin) error:', err);
      }
    }
  }
);

exports.notificarCambioPedido = onDocumentUpdated(
  { document: 'pedidos/{pedidoId}', region: 'us-central1' },
  async (event) => {
    const before = event.data.before.data();
    const after  = event.data.after.data();

    // Solo notificar si realmente cambió el estado
    if (!before || !after || before.estado === after.estado) return;

    const userId = after.userId;
    if (!userId) return;

    // Leer el token FCM del usuario desde Firestore
    const userRef  = admin.firestore().collection('users').doc(userId);
    const userSnap = await userRef.get();
    if (!userSnap.exists) return;

    const fcmToken = userSnap.data()?.fcmToken;
    if (!fcmToken) return;

    // Mensajes según el nuevo estado
    const mensajes = {
      en_revision: {
        title: '⏳ Pedido en revisión',
        body: 'Estamos revisando tu Nudra. Te avisaremos cuando esté confirmado.',
      },
      confirmado: {
        title: '✅ ¡Nudra confirmada!',
        body: 'Tu kit fue confirmado y pronto estará en camino.',
      },
      en_camino: {
        title: '🚚 ¡Tu Nudra va en camino!',
        body: 'Tu kit está en ruta. Prepárate para recibirlo.',
      },
      entregado: {
        title: '📦 ¡Nudra entregada!',
        body: '¡Tu kit fue entregado! Esperamos que lo disfrutes.',
      },
      cancelado: {
        title: '❌ Pedido cancelado',
        body: 'Tu pedido fue cancelado. Contáctanos si tienes preguntas.',
      },
    };

    const msg = mensajes[after.estado];
    if (!msg) return;

    try {
      await admin.messaging().send({
        token: fcmToken,
        notification: { title: msg.title, body: msg.body },
        webpush: {
          notification: {
            icon: '/icons/Icon-192.png',
            badge: '/icons/Icon-192.png',
            requireInteraction: false,
          },
          fcmOptions: { link: '/' },
        },
      });
      console.log(`Notificación enviada a userId=${userId} estado=${after.estado}`);
    } catch (err) {
      // Token inválido o expirado — limpiar para no reintentar
      if (
        err.code === 'messaging/registration-token-not-registered' ||
        err.code === 'messaging/invalid-registration-token'
      ) {
        await userRef.update({ fcmToken: admin.firestore.FieldValue.delete() });
        console.warn(`Token FCM inválido eliminado para userId=${userId}`);
      } else {
        console.error('Error enviando notificación FCM:', err);
      }
    }
  }
);
