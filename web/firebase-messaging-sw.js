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

// Manejar mensajes en background (app cerrada o en background)
messaging.onBackgroundMessage(function (payload) {
  const title = payload.notification?.title || 'Nudra';
  const options = {
    body: payload.notification?.body || '',
    icon: '/icons/Icon-192.png',
    badge: '/icons/Icon-192.png',
    data: { url: payload.data?.url || '/' },
  };
  self.registration.showNotification(title, options);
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
