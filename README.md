# Nudra — Plataforma de Kits de Cocina

PWA de suscripción semanal de kits de cocina, desarrollada para operar en León, Gto., México. El usuario personaliza su plan según porciones, días de cocina y perfil nutricional; recibe un kit con ingredientes exactos y recetas paso a paso cada semana.

**Demo en vivo:** [nudra-app.web.app](https://nudra-app.web.app)

---

## Stack tecnológico

| Capa | Tecnología |
|---|---|
| Frontend | Flutter (PWA — compilado a Web con CanvasKit) |
| Estado | Riverpod |
| Backend | Firebase Firestore + Firebase Auth |
| Pagos | Stripe (PaymentIntents via Cloud Functions) |
| Notificaciones | Firebase Cloud Messaging (FCM web push) |
| Serverless | Firebase Cloud Functions v2 (Node.js 22) |
| Hosting | Firebase Hosting |

---

## Funcionalidades principales

- **Onboarding de 3 pasos** — porciones, dias de cocina y perfil nutricional (Saludable / Alto en proteina / Cocina regional)
- **Seleccion semanal de recetas** — filtrado por perfil, contador de porciones por receta
- **Checkout seguro** — PaymentIntent via Cloud Function, client_secret en sessionStorage (nunca en URL)
- **Notificaciones push** — FCM web push para usuarios (cambio de estado de pedido) y admin (nuevo pedido, mensajes de soporte)
- **Nudra Score** — indicador de perfil completo con lista de pendientes por completar
- **Panel de administracion** — gestion de pedidos, recetas, usuarios y chat de soporte
- **Chat de soporte** — mensajeria en tiempo real con Firestore streams
- **iOS PWA** — soporte especial: keepalive de rAF, recuperacion de WebGL context loss, recarga tras background prolongado

---

## Arquitectura

```
lib/
  core/
    firebase/      # Configuracion Firebase
    providers/     # Auth provider (Riverpod)
    services/      # Servicios: auth, user, recipe, pedido, chat, stripe, FCM
    theme/         # AppColors, tipografia
    widgets/       # Componentes compartidos (nav, blob decoration, etc.)
  features/
    admin/         # Panel admin (pedidos, recetas, usuarios, chats)
    chat/          # Chat de soporte usuario <-> admin
    recipes/       # Home, seleccion de recetas, detalle de kit
    user/          # Onboarding, perfil, mapa de direccion
```

Patron **Feature-First** con servicios puros. Cada feature es independiente; los servicios se inyectan directamente sin locator global.

---

## Flujo de pago (seguridad)

```
Flutter -> Cloud Function crearPagoIntentHttp
        -> Stripe PaymentIntent
        -> client_secret -> sessionStorage['nudra_cs']
        -> navigate to /payment.html
payment.html -> lee sessionStorage -> borra inmediatamente
             -> Stripe Elements -> confirmar pago
             -> actualizar estado pedido
```

El `client_secret` nunca aparece en la URL ni en Firestore.

---

## Setup local

### Requisitos

- Flutter 3.x
- Firebase CLI (`npm install -g firebase-tools`)
- Node.js 22+
- Cuenta de Stripe (modo test)

### Configuracion Firebase

1. Crea un proyecto en [Firebase Console](https://console.firebase.google.com)
2. Activa: Authentication (Google + Email), Firestore, Cloud Functions, Hosting, Cloud Messaging
3. Copia `lib/core/firebase/firebase_options.example.dart` como `firebase_options.dart` y llena los valores con los de tu proyecto
4. Actualiza `web/firebase-messaging-sw.js` con el mismo `firebaseConfig`
5. Configura los secretos via Secret Manager:

```bash
firebase functions:secrets:set STRIPE_SECRET_KEY
firebase functions:secrets:set TEST_ADMIN_TOKEN
firebase functions:secrets:set TEST_USER_ID
```

### Ejecutar en desarrollo

```bash
flutter run -d chrome
```

### Build y deploy

```bash
flutter build web --release
firebase deploy --only hosting:app,functions
```

---

## Notas de seguridad

- Las Firebase web API keys son publicas por diseno — la seguridad se aplica via Firestore Security Rules y dominios autorizados en Firebase Console
- El Stripe secret key se gestiona via Firebase Secret Manager, nunca hardcodeado en el codigo
- El service account de Firebase nunca se sube al repositorio (ver `.gitignore`)
