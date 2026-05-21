// Service Worker para notificaciones push de Firebase Cloud Messaging.
// IMPORTANTE: Debe estar en la raíz del hosting (web/).
// Firebase Messaging lo registra bajo firebase-cloud-messaging-push-scope
// — no interfiere con el service worker de Flutter.

importScripts('https://www.gstatic.com/firebasejs/10.7.1/firebase-app-compat.js');
importScripts('https://www.gstatic.com/firebasejs/10.7.1/firebase-messaging-compat.js');

firebase.initializeApp({
  apiKey: 'AIzaSyBsLpEw6vDebZub5kTG_FR73QQd9fwml-k',
  authDomain: 'nudra-app.firebaseapp.com',
  projectId: 'nudra-app',
  storageBucket: 'nudra-app.firebasestorage.app',
  messagingSenderId: '827401328955',
  appId: '1:827401328955:web:7e946f612f9ecb18883f1e',
});

const messaging = firebase.messaging();

// onBackgroundMessage se registra para que el SDK reconozca este SW como
// el manejador de FCM. NO llamamos showNotification() aquí porque los mensajes
// ya incluyen el campo `notification` con opciones `webpush` (icon, badge,
// requireInteraction, fcmOptions.link), y el SDK los muestra automáticamente.
// Llamar showNotification() manualmente causaría que la notificación aparezca
// dos veces.
messaging.onBackgroundMessage(function (_payload) {
  // Intencional: sin showNotification() — FCM auto-muestra desde notification+webpush.
});

// Al tocar la notificación, abrir/enfocar el PWA
self.addEventListener('notificationclick', function (event) {
  event.notification.close();
  const url = event.notification.data?.url || '/';
  event.waitUntil(
    clients.matchAll({ type: 'window', includeUncontrolled: true }).then(function (clientList) {
      for (const client of clientList) {
        if (client.url.startsWith(self.location.origin) && 'focus' in client) {
          return client.focus();
        }
      }
      if (clients.openWindow) return clients.openWindow(url);
    })
  );
});
