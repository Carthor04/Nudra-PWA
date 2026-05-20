# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project

**Nudra** — Flutter PWA for a weekly cooking kit subscription service based in León, Gto., Mexico. Targets web (PWA) first, with iOS/Android planned. UI and user-facing copy is in Spanish.

## Commands

```bash
flutter pub get          # Install dependencies
flutter run -d chrome    # Run in Chrome (debug)
flutter build web        # Production build → build/web/
flutter analyze          # Static analysis
flutter test             # All tests
flutter test test/widget_test.dart  # Single test file
flutter format lib/      # Format code
firebase deploy          # Deploy to Firebase Hosting (nudra-app)
```

## Architecture

**Pattern:** Feature-First modular structure with Riverpod state management.

**Data flow:**
```
ConsumerWidget → Riverpod Provider → Service → Firebase (Auth / Firestore)
```

**`lib/core/`** — Shared infrastructure used across features:
- `firebase/` — Firebase initialization and platform options
- `providers/` — Global Riverpod providers (`authStateProvider`, `currentUserProvider`, `preselectedRecipeNotifier`)
- `services/` — `AuthService` (email+password, Google OAuth), `RecipeService`, `PedidoService` (orders), `UserService` (profile/onboarding), `RecipeRecommenderService`
- `theme/` — Brand colors (#1D4A3A dark green, #1D9E75 accent, #F5A623 CTA), typography (DM Serif Display / Plus Jakarta Sans / Quicksand), 430px max-width constraint
- `widgets/` — `NudraButton`, `BlobDecoration`, `LayoutWithNav`

**`lib/features/`** — UI and models per domain:
- `auth/` — Login, register screens and controllers
- `recipes/` — Home, recipe selection, recipe detail, kit details, order confirmation, payment screens
- `user/` — `UserModel` with `NutritionalProfile` (allergies, dietType, caloriesTarget)
- `orders/` — `OrderModel` (userId, week, selectedRecipeIds, deliveryStatus)
- `subscription/` — `SubscriptionModel`
- `splash/` — Splash screen, routes on auth state

**Firestore collections:**
- `recetas` — Recipe catalog (title, ingredients, nutritionTags, portions, caloriesPerPortion, active)
- `users` — User profiles (name, email, onboarding state, NutritionalProfile)
- `pedidos` — Orders (userId, recetas, estado, entrega info, timestamps)

## Recipe Recommender

`RecipeRecommenderService` filters by user allergies (ingredient matching) then ranks by dietType match and calorie proximity, returning the top 5 recipes. This is the core personalization logic.

## PWA Notes

Firebase Hosting is configured with SPA rewrites (all routes → `/index.html`). CORS headers are set for Google Sign-In popup auth. The `web/index.html` includes the Google Sign-In client ID and install-prompt handlers.

## Project Rules (from PROYECTO.md)

- Pure Dart classes — no code generators (e.g., no build_runner / json_serializable) yet
- Prioritize readability over cleverness
- Design for mobile scaling from the start (430px max width)
- Follow the Feature-First modular pattern and Riverpod for all state
