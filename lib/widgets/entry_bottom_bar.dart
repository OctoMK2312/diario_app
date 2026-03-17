import 'package:flutter/material.dart';

class EntryBottomBar extends StatelessWidget {
  final VoidCallback onPickGallery;
  final VoidCallback onPickCamera;
  final VoidCallback onToggleRecord;
  final VoidCallback onSave;
  final bool isRecording;

  const EntryBottomBar({
    super.key,
    required this.onPickGallery,
    required this.onPickCamera,
    required this.onToggleRecord,
    required this.onSave,
    required this.isRecording,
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
          // ACTUALIZADO: Botón de grabación dinámico
          IconButton(
            icon: Icon(
              isRecording
                  ? Icons.stop_circle_outlined
                  : Icons.mic_none_outlined,
            ),
            color: isRecording
                ? colorScheme.error
                : null, // Se pone rojo si graba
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
