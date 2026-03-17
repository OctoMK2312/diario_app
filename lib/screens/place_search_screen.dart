import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class PlaceSearchScreen extends StatefulWidget {
  const PlaceSearchScreen({super.key});

  @override
  State<PlaceSearchScreen> createState() => _PlaceSearchScreenState();
}

class _PlaceSearchScreenState extends State<PlaceSearchScreen> {
  // Pon tu API Key aquí dentro de las comillas
  final String _apiKey = "AIzaSyDh_DrzcUxHKfQQ3G2MOdByv3qohv70O24";

  List<dynamic> _placeList = [];
  bool _isLoading = false;

  // Esta función llama a Google cada vez que escribes una letra
  void _getPlaces(String query) async {
    if (query.isEmpty) {
      setState(() {
        _placeList = [];
      });
      return;
    }

    setState(() => _isLoading = true);

    // URL oficial de Google Places Autocomplete
    final String url =
        "https://maps.googleapis.com/maps/api/place/autocomplete/json?input=$query&key=$_apiKey&language=es";

    try {
      final response = await http.get(Uri.parse(url));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['status'] == 'OK') {
          setState(() {
            _placeList = data['predictions'];
          });
        } else {
          setState(() {
            _placeList = [];
          });
        }
      }
    } catch (e) {
      // Si hay error de internet, limpiamos la lista
      setState(() {
        _placeList = [];
      });
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        titleSpacing: 0,
        title: TextField(
          autofocus: true, // Abre el teclado automáticamente
          style: const TextStyle(fontSize: 18),
          decoration: InputDecoration(
            hintText: 'Buscar un lugar...',
            border: InputBorder.none,
            hintStyle: TextStyle(
              color: colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
            ),
          ),
          onChanged: _getPlaces, // Busca automáticamente mientras escribes
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1.0),
          child: _isLoading
              ? const LinearProgressIndicator(
                  minHeight: 1,
                ) // Barrita de carga sutil
              : Divider(
                  height: 1,
                  color: colorScheme.outlineVariant.withValues(alpha: 0.5),
                ),
        ),
      ),
      body: ListView.builder(
        itemCount: _placeList.length,
        itemBuilder: (context, index) {
          final place = _placeList[index];

          // Google nos devuelve el nombre principal y el secundario (ej. "Starbucks" y "Av. Reforma, CDMX")
          final mainText = place['structured_formatting']['main_text'];
          final secondaryText =
              place['structured_formatting']['secondary_text'] ?? '';

          return ListTile(
            leading: Icon(Icons.location_on, color: colorScheme.primary),
            title: Text(
              mainText,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: secondaryText.isNotEmpty ? Text(secondaryText) : null,
            onTap: () {
              // Cuando tocamos un lugar, regresamos el nombre completo a la pantalla anterior
              Navigator.pop(context, place['description']);
            },
          );
        },
      ),
    );
  }
}
