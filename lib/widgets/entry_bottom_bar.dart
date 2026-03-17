// lib/widgets/entry_bottom_bar.dart
import 'package:flutter/material.dart';

class EntryBottomBar extends StatelessWidget {
  final VoidCallback onPickGallery;
  final VoidCallback onPickCamera;
  final VoidCallback onToggleRecord;
  final VoidCallback onPickLocation; // NUEVO
  final VoidCallback onSave;
  final bool isRecording;
  final bool isFetchingLocation; // NUEVO

  const EntryBottomBar({
    super.key,
    required this.onPickGallery,
    required this.onPickCamera,
    required this.onToggleRecord,
    required this.onPickLocation,
    required this.onSave,
    required this.isRecording,
    required this.isFetchingLocation,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return BottomAppBar(
      color: colorScheme.surfaceContainerLow,
      elevation: 0,
      padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 12.0),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.image_outlined),
            tooltip: 'Añadir imagen de galería',
            onPressed: onPickGallery,
          ),
          IconButton(
            icon: const Icon(Icons.camera_alt_outlined),
            tooltip: 'Tomar foto',
            onPressed: onPickCamera,
          ),
          // ACTUALIZADO: Ícono de ubicación con estado de carga
          IconButton(
            icon: isFetchingLocation
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.location_on_outlined),
            tooltip: 'Añadir ubicación',
            onPressed: isFetchingLocation ? null : onPickLocation,
          ),
          IconButton(
            icon: Icon(
              isRecording
                  ? Icons.stop_circle_outlined
                  : Icons.mic_none_outlined,
            ),
            color: isRecording ? colorScheme.error : null,
            tooltip: isRecording ? 'Detener grabación' : 'Grabar nota de voz',
            onPressed: onToggleRecord,
          ),
          const Spacer(),
          IconButton.filled(
            tooltip: 'Guardar',
            onPressed: onSave,
            icon: const Icon(Icons.check),
          ),
        ],
      ),
    );
  }
}
