import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:diario_app/screens/place_search_screen.dart'; // Tu buscador anterior

class MapPickerScreen extends StatefulWidget {
  const MapPickerScreen({super.key});

  @override
  State<MapPickerScreen> createState() => _MapPickerScreenState();
}

class _MapPickerScreenState extends State<MapPickerScreen> {
  GoogleMapController? _mapController;

  // Posición inicial por defecto (Ciudad de México)
  LatLng _centerPosition = const LatLng(19.432608, -99.133209);

  String _currentAddress = "Buscando dirección...";
  bool _isMoving = false;

  @override
  void dispose() {
    _mapController?.dispose();
    super.dispose();
  }

  // 1. Obtener dirección a partir de las coordenadas del pin central
  Future<void> _getAddressFromLatLng(LatLng position) async {
    try {
      List<Placemark> placemarks = await placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );

      if (placemarks.isNotEmpty) {
        Placemark place = placemarks[0];
        // Construimos una dirección bonita
        String name = place.name ?? '';
        String street = place.thoroughfare ?? '';
        String city = place.locality ?? place.subAdministrativeArea ?? '';

        // Evitamos duplicar nombres si la calle y el nombre son iguales
        String address = name.isNotEmpty && name != street ? '$name, ' : '';
        address += '$street, $city'.trim();

        // Limpiamos comas sueltas
        if (address.startsWith(',')) address = address.substring(1).trim();

        setState(() {
          _currentAddress = address.isEmpty ? "Dirección desconocida" : address;
        });
      }
    } catch (e) {
      setState(() {
        _currentAddress = "No se pudo obtener la dirección";
      });
    }
  }

  // 2. Mover la cámara a la ubicación actual del usuario mediante GPS
  Future<void> _goToCurrentLocation() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return;

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) return;
      }

      Position position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );

      final latLng = LatLng(position.latitude, position.longitude);
      _mapController?.animateCamera(CameraUpdate.newLatLngZoom(latLng, 16));
    } catch (e) {
      // Ignorar si falla el GPS, se quedará en la posición por defecto
    }
  }

  // 3. Abrir tu buscador, y si elige algo, el mapa vuela hacia allá
  Future<void> _searchAndMove() async {
    final selectedAddress = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (context) => const PlaceSearchScreen()),
    );

    if (selectedAddress != null && selectedAddress.isNotEmpty) {
      try {
        // Traducimos el texto a coordenadas
        List<Location> locations = await locationFromAddress(selectedAddress);
        if (locations.isNotEmpty) {
          final latLng = LatLng(
            locations.first.latitude,
            locations.first.longitude,
          );
          _mapController?.animateCamera(CameraUpdate.newLatLngZoom(latLng, 17));
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('No pudimos encontrar ese lugar en el mapa'),
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: Stack(
        children: [
          // MAPA DE FONDO
          GoogleMap(
            initialCameraPosition: CameraPosition(
              target: _centerPosition,
              zoom: 14,
            ),
            myLocationEnabled: true,
            myLocationButtonEnabled: false, // Usaremos nuestro propio botón
            zoomControlsEnabled: false,
            mapToolbarEnabled: false,
            onMapCreated: (GoogleMapController controller) {
              _mapController = controller;
              _goToCurrentLocation();
            },
            onCameraMove: (CameraPosition position) {
              setState(() {
                _centerPosition = position.target;
                _isMoving = true;
              });
            },
            onCameraIdle: () {
              setState(() {
                _isMoving = false;
              });
              _getAddressFromLatLng(_centerPosition);
            },
          ),

          // PIN FLOTANTE EN EL CENTRO
          Center(
            child: Padding(
              // Empujamos el pin hacia arriba para que la "punta" apunte al centro exacto
              padding: const EdgeInsets.only(bottom: 40.0),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                transform: Matrix4.translationValues(0, _isMoving ? -15 : 0, 0),
                child: Icon(
                  Icons.location_on,
                  size: 50,
                  color: colorScheme.primary,
                  shadows: const [
                    Shadow(
                      color: Colors.black26,
                      blurRadius: 8,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // BARRA SUPERIOR (Buscador y botón de atrás)
          Positioned(
            top: MediaQuery.of(context).padding.top + 10,
            left: 16,
            right: 16,
            child: Row(
              children: [
                FloatingActionButton.small(
                  heroTag: 'backBtn',
                  backgroundColor: colorScheme.surface,
                  onPressed: () => Navigator.pop(context),
                  child: const Icon(Icons.arrow_back),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: InkWell(
                    onTap: _searchAndMove,
                    borderRadius: BorderRadius.circular(24),
                    child: Container(
                      height: 48,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: colorScheme.surface,
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: const [
                          BoxShadow(
                            color: Colors.black12,
                            blurRadius: 10,
                            offset: Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.search,
                            color: colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 12),
                          Text(
                            'Buscar un lugar...',
                            style: TextStyle(
                              color: colorScheme.onSurfaceVariant,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // BOTÓN DE UBICACIÓN ACTUAL
          Positioned(
            bottom: 150,
            right: 16,
            child: FloatingActionButton.small(
              heroTag: 'gpsBtn',
              backgroundColor: colorScheme.surface,
              onPressed: _goToCurrentLocation,
              child: Icon(Icons.my_location, color: colorScheme.primary),
            ),
          ),

          // TARJETA INFERIOR DE CONFIRMACIÓN
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
              decoration: BoxDecoration(
                color: colorScheme.surface,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(24),
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black12,
                    blurRadius: 10,
                    offset: Offset(0, -2),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Ubicación seleccionada',
                    style: TextStyle(
                      color: colorScheme.primary,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(Icons.place, color: colorScheme.onSurfaceVariant),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _isMoving ? 'Buscando...' : _currentAddress,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.bold),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: FilledButton(
                      // Deshabilitamos el botón mientras se mueve el mapa
                      onPressed: _isMoving
                          ? null
                          : () {
                              Navigator.pop(context, _currentAddress);
                            },
                      child: const Text(
                        'Confirmar Ubicación',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
