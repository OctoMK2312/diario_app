import 'dart:io';
import 'package:flutter/material.dart';

class ImagePreviewWidget extends StatelessWidget {
  final String imagePath;
  final bool isEditing;
  final VoidCallback onRemove;

  const ImagePreviewWidget({
    super.key,
    required this.imagePath,
    required this.isEditing,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12.0),
      child: Stack(
        alignment: Alignment.topRight,
        children: [
          Container(
            width: double.infinity,
            height: 200,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              image: DecorationImage(
                image: FileImage(File(imagePath)),
                fit: BoxFit.cover,
              ),
            ),
          ),
          if (isEditing)
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: IconButton.filled(
                style: IconButton.styleFrom(
                  backgroundColor: colorScheme.errorContainer,
                ),
                icon: Icon(
                  Icons.close,
                  color: colorScheme.onErrorContainer,
                  size: 20,
                ),
                onPressed: onRemove,
              ),
            ),
        ],
      ),
    );
  }
}
