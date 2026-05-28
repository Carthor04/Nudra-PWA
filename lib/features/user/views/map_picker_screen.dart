import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
// ignore: avoid_web_libraries_in_flutter
import 'dart:html' as html;
import '../../../core/theme/app_colors.dart';

class MapPickerScreen extends StatefulWidget {
  /// Coordenadas iniciales (si el usuario ya tenía una ubicación guardada).
  final LatLng? initialPosition;

  const MapPickerScreen({super.key, this.initialPosition});

  @override
  State<MapPickerScreen> createState() => _MapPickerScreenState();
}

class _MapPickerScreenState extends State<MapPickerScreen> {
  // Centro por defecto: León, Guanajuato
  static const _leonGto = LatLng(21.1221, -101.6822);

  late final MapController _mapController;
  LatLng? _pinPosition;
  bool _locating = false;

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
    _pinPosition = widget.initialPosition;
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  Future<void> _goToMyLocation() async {
    setState(() => _locating = true);
    try {
      final pos = await html.window.navigator.geolocation.getCurrentPosition(
        enableHighAccuracy: true,
        timeout: const Duration(seconds: 10),
      );
      final latLng = LatLng(
        pos.coords!.latitude!.toDouble(),
        pos.coords!.longitude!.toDouble(),
      );
      _mapController.move(latLng, 17);
      setState(() => _pinPosition = latLng);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se pudo obtener la ubicación. Verifica los permisos.')),
        );
      }
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final initial = widget.initialPosition ?? _leonGto;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.primaryDark,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text(
          'Coloca tu pin de entrega',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
        ),
        actions: [
          if (_pinPosition != null)
            TextButton(
              onPressed: () => Navigator.pop(context, _pinPosition),
              child: const Text(
                'Confirmar',
                style: TextStyle(
                  color: AppColors.cta,
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
            ),
        ],
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: initial,
              initialZoom: 15,
              onTap: (_, latlng) => setState(() => _pinPosition = latlng),
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'mx.nudra.app',
              ),
              if (_pinPosition != null)
                MarkerLayer(
                  markers: [
                    Marker(
                      point: _pinPosition!,
                      width: 48,
                      height: 56,
                      child: const Column(
                        children: [
                          Icon(Icons.location_pin, color: AppColors.cta, size: 40),
                          Text(
                            'Aquí',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primaryDark,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
            ],
          ),

          // Instrucción en la parte superior
          Positioned(
            top: 12,
            left: 16,
            right: 16,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.92),
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 8),
                ],
              ),
              child: const Row(
                children: [
                  Icon(Icons.touch_app_rounded, color: AppColors.primaryAccent, size: 18),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Toca el mapa para colocar el pin en la entrada de tu domicilio',
                      style: TextStyle(fontSize: 12, color: AppColors.primaryDark),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Botón "Mi ubicación"
          Positioned(
            bottom: 24,
            right: 16,
            child: FloatingActionButton.small(
              onPressed: _locating ? null : _goToMyLocation,
              backgroundColor: Colors.white,
              tooltip: 'Mi ubicación',
              child: _locating
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primaryAccent),
                    )
                  : const Icon(Icons.my_location_rounded, color: AppColors.primaryAccent),
            ),
          ),
        ],
      ),
    );
  }
}
