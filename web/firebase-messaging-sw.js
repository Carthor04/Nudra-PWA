// Service Worker para notificaciones push de Firebase Cloud Messaging.
// IMPORTANTE: Debe estar en la raíz del hosting (web/).
// Firebase Messaging lo registra bajo firebase-cloud-messaging-push-scope
// — no interfiere con el service worker de Flutter.

importScripts('https://www.gstatic.com/firebasejs/10.7.1/firebase-app-compat.js');
importScripts('https://www.gstatic.com/firebasejs/10.7.1/firebase-messaging-compat.js');

firebase.initializeApp({
  apiKey: 'AIzaSyCGNGSwp_qVwWiAmqcyLzsHm24ZQ4oSbwU',
  authDomain: 'diilococina.firebaseapp.com',
  projectId: 'diilococina',
  storageBucket: 'diilococina.firebasestorage.app',
  messagingSenderId: '1019942205649',
  appId: '1:1019942205649:web:c2650b402ec31588f7edf0',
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
