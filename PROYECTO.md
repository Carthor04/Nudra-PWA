# PROYECTO: App de Kits de Cocina - León, Gto.

## Resumen Ejecutivo
Plataforma de suscripción semanal de kits de cocina. El usuario personaliza su menú según perfiles nutricionales (Saludable, Alto en Proteína, Regional Mexicana). 
- **Modelo:** Suscripción semanal.
- **Logística:** Entrega semanal en zona norte de León y Puerto Interior.

## Stack Tecnológico
- **Frontend:** Flutter (PWA, multiplataforma).
- **Backend:** Firebase (Firestore, Auth).
- **Estado:** Riverpod.
- **Arquitectura:** Feature-First (modular).

## Flujo de Trabajo con IA
1. **Antigravity:** Arquitecto técnico y generador de código.
2. **Claude:** Consultor estratégico, tutor de código y redactor de contenidos.
3. **Stich:** Prototipado visual de UI.

## Reglas para las IAs
- **Código:** Clases puras de Dart (sin generadores de código por ahora).
- **Enfoque:** Priorizar legibilidad y mantenibilidad sobre la velocidad de escritura.
- **Contexto:** Siempre considerar la escalabilidad de la PWA a aplicaciones móviles nativas.

## Roadmap de Lanzamiento
- [ ] Integración de diseño de UI de Stitch a Flutter.
- [ ] Conexión a Firebase (Auth y Firestore).
- [ ] Implementación de lógica de selección de recetas (RecipeRecommender).
- [ ] Lanzamiento MVP zona Norte León.