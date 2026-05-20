import 'package:flutter/material.dart';

// Notifier global para preseleccionar receta desde cualquier pantalla
final ValueNotifier<String?> preselectedRecipeNotifier = ValueNotifier<String?>(null);
