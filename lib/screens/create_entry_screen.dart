import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:record/record.dart';

// TUS PANTALLAS Y WIDGETS
import 'package:diario_app/screens/map_picker_screen.dart';
import 'package:diario_app/widgets/image_preview_widget.dart';
import 'package:diario_app/widgets/entry_bottom_bar.dart';
import 'package:diario_app/widgets/audio_player_widget.dart';
import 'package:diario_app/widgets/location_display_widget.dart';

class CreateEntryScreen extends StatefulWidget {
  const CreateEntryScreen({super.key, this.initialEntry});
  final Map<dynamic, dynamic>? initialEntry;

  @override
  State<CreateEntryScreen> createState() => _CreateEntryScreenState();
}

class _CreateEntryScreenState extends State<CreateEntryScreen> {
  late final TextEditingController titleController;
  late final TextEditingController contentController;
  late DateTime selectedDate;

  late bool _isEditing;
  late String _currentMood;

  // IMAGEN
  String? _imagePath;
  final ImagePicker _picker = ImagePicker();

  // AUDIO
  String? _audioPath;
  late final AudioRecorder _audioRecorder;
  bool _isRecording = false;

  // UBICACIÓN
  String? _locationAddress;

  final List<Map<String, String>> estadosDeAnimo = [
    {'emoji': '🤩', 'label': 'Genial'},
    {'emoji': '😃', 'label': 'Bien'},
    {'emoji': '😐', 'label': 'Normal'},
    {'emoji': '😔', 'label': 'Mal'},
    {'emoji': '😡', 'label': 'Enojado'},
  ];

  @override
  void initState() {
    super.initState();
    _isEditing = widget.initialEntry == null;
    _currentMood = widget.initialEntry?['mood'] ?? '😐';

    // Cargar datos existentes si estamos editando
    _imagePath = widget.initialEntry?['imagePath'];
    _audioPath = widget.initialEntry?['audioPath'];
    _locationAddress = widget.initialEntry?['location'];

    _audioRecorder = AudioRecorder();

    titleController = TextEditingController(
      text: widget.initialEntry?['title'] ?? '',
    );
    contentController = TextEditingController(
      text: widget.initialEntry?['content'] ?? '',
    );

    if (widget.initialEntry != null && widget.initialEntry!['date'] != null) {
      try {
        selectedDate = DateTime.parse(widget.initialEntry!['date']);
      } catch (e) {
        selectedDate = DateTime.now();
      }
    } else {
      selectedDate = DateTime.now();
    }
  }

  @override
  void dispose() {
    titleController.dispose();
    contentController.dispose();
    _audioRecorder.dispose();
    super.dispose();
  }

  // --- LÓGICA DE AUDIO ---
  Future<void> _toggleRecording() async {
    try {
      if (_isRecording) {
        final path = await _audioRecorder.stop();
        setState(() {
          _isRecording = false;
          _audioPath = path;
        });
      } else {
        if (await _audioRecorder.hasPermission()) {
          final Directory appDocsDir = await getApplicationDocumentsDirectory();
          String fileName =
              'audio_${DateTime.now().millisecondsSinceEpoch}.m4a';
          final String targetPath = p.join(appDocsDir.path, fileName);

          await _audioRecorder.start(
            const RecordConfig(encoder: AudioEncoder.aacLc),
            path: targetPath,
          );

          setState(() {
            _isRecording = true;
          });
        } else {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Necesitamos permiso de micrófono para grabar'),
              ),
            );
          }
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Error al procesar el audio')),
        );
      }
    }
  }

  // --- LÓGICA DE IMAGEN ---
  Future<void> _pickAndSaveImage(ImageSource source) async {
    try {
      final XFile? image = await _picker.pickImage(
        source: source,
        maxWidth: 1000,
        imageQuality: 85,
      );

      if (image == null) return;

      final Directory appDocsDir = await getApplicationDocumentsDirectory();
      String fileName =
          '${DateTime.now().millisecondsSinceEpoch}${p.extension(image.path)}';
      final String targetPath = p.join(appDocsDir.path, fileName);

      final File savedImage = await File(image.path).copy(targetPath);

      setState(() {
        _imagePath = savedImage.path;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Error al cargar la imagen')),
        );
      }
    }
  }

  // --- LÓGICA DE UBICACIÓN (GOOGLE MAPS) ---
  Future<void> _openMapPicker() async {
    final selectedLocation = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (context) => const MapPickerScreen()),
    );

    if (selectedLocation != null) {
      setState(() {
        _locationAddress = selectedLocation;
      });
    }
  }

  // --- LÓGICA DE GUARDADO ---
  Map<String, dynamic> _buildEntryData(String? mood) {
    return {
      'title': titleController.text.trim().isEmpty
          ? 'Sin título'
          : titleController.text.trim(),
      'content': contentController.text.trim(),
      'date': selectedDate.toIso8601String(),
      'mood': mood ?? _currentMood,
      'imagePath': _imagePath,
      'audioPath': _audioPath,
      'location': _locationAddress,
    };
  }

  Future<void> _saveWithMoodAsk(ColorScheme colorScheme) async {
    final content = contentController.text.trim();
    if (content.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('El contenido no puede estar vacío')),
      );
      return;
    }

    final String? emojiSeleccionado = await _preguntarAnimo(
      context,
      colorScheme,
    );
    if (emojiSeleccionado != null && mounted) {
      Navigator.pop(context, _buildEntryData(emojiSeleccionado));
    }
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );

    if (picked != null && picked != selectedDate) {
      setState(() {
        selectedDate = picked;
      });
    }
  }

  Future<String?> _preguntarAnimo(
    BuildContext context,
    ColorScheme colorScheme,
  ) {
    return showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (BuildContext context) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 32.0, left: 16.0, right: 16.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '¿Cómo te sientes en esta entrada?',
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: estadosDeAnimo.map((animo) {
                  return InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => Navigator.pop(context, animo['emoji']),
                    child: Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: Column(
                        children: [
                          Text(
                            animo['emoji']!,
                            style: const TextStyle(fontSize: 40),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            animo['label']!,
                            style: Theme.of(context).textTheme.labelMedium
                                ?.copyWith(color: colorScheme.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<bool> _confirmarBorrado(
    BuildContext context,
    ColorScheme colorScheme,
  ) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('¿Eliminar entrada?'),
          content: const Text(
            'Esta acción no se puede deshacer. ¿Estás seguro?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              style: TextButton.styleFrom(foregroundColor: colorScheme.error),
              child: const Text('Eliminar'),
            ),
          ],
        );
      },
    );
    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;

        // Detener grabación si le da atrás mientras graba
        if (_isRecording) await _toggleRecording();

        if (!mounted) return;

        if (!_isEditing) {
          Navigator.pop(context);
          return;
        }

        final content = contentController.text.trim();
        if (content.isNotEmpty) {
          // Auto-guardado
          Navigator.pop(context, _buildEntryData(null));
        } else {
          Navigator.pop(context);
        }
      },
      child: Scaffold(
        backgroundColor: colorScheme.surface,
        appBar: AppBar(
          title: Text(
            _isEditing
                ? (widget.initialEntry == null
                      ? 'Nueva Entrada'
                      : 'Editar Entrada')
                : 'Mi Diario',
          ),
          centerTitle: true,
          actions: _isEditing
              ? null
              : [
                  PopupMenuButton<String>(
                    onSelected: (value) async {
                      if (value == 'delete') {
                        final confirmar = await _confirmarBorrado(
                          context,
                          colorScheme,
                        );
                        if (confirmar && context.mounted) {
                          Navigator.pop(context, {'action': 'delete'});
                        }
                      }
                    },
                    itemBuilder: (context) => [
                      PopupMenuItem(
                        value: 'delete',
                        child: Row(
                          children: [
                            Icon(
                              Icons.delete_outline,
                              size: 20,
                              color: colorScheme.error,
                            ),
                            const SizedBox(width: 12),
                            Text(
                              'Eliminar',
                              style: TextStyle(color: colorScheme.error),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
        ),
        body: _isEditing
            ? _buildEditMode(theme, colorScheme)
            : _buildReadOnlyMode(theme, colorScheme),

        floatingActionButton: _isEditing
            ? null
            : FloatingActionButton.extended(
                onPressed: () => setState(() => _isEditing = true),
                icon: const Icon(Icons.edit_outlined),
                label: const Text('Editar'),
              ),

        bottomNavigationBar: _isEditing
            ? EntryBottomBar(
                onPickGallery: () => _pickAndSaveImage(ImageSource.gallery),
                onPickCamera: () => _pickAndSaveImage(ImageSource.camera),
                onToggleRecord: _toggleRecording,
                isRecording: _isRecording,
                onPickLocation: _openMapPicker,
                isFetchingLocation: false,
                onSave: () => _saveWithMoodAsk(colorScheme),
              )
            : null,
      ),
    );
  }

  Widget _buildReadOnlyMode(ThemeData theme, ColorScheme colorScheme) {
    final dateString =
        '${selectedDate.day.toString().padLeft(2, '0')}/${selectedDate.month.toString().padLeft(2, '0')}/${selectedDate.year}';

    return SingleChildScrollView(
      padding: const EdgeInsets.only(
        left: 24.0,
        right: 24.0,
        top: 16.0,
        bottom: 88.0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(_currentMood, style: const TextStyle(fontSize: 40)),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      titleController.text.isEmpty
                          ? 'Sin título'
                          : titleController.text,
                      style: theme.textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      dateString,
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: colorScheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // MOSTRAR UBICACIÓN
          if (_locationAddress != null)
            LocationDisplayWidget(
              location: _locationAddress!,
              isEditing: false,
              onRemove: () {},
            ),

          // MOSTRAR IMAGEN
          if (_imagePath != null)
            ImagePreviewWidget(
              imagePath: _imagePath!,
              isEditing: false,
              onRemove: () {},
            ),

          // MOSTRAR AUDIO
          if (_audioPath != null)
            AudioPlayerWidget(
              audioPath: _audioPath!,
              isEditing: false,
              onRemove: () {},
            ),

          Divider(color: colorScheme.outlineVariant.withValues(alpha: 0.5)),
          const SizedBox(height: 16),
          SelectableText(
            contentController.text,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: colorScheme.onSurface,
              height: 1.6,
              fontSize: 18,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEditMode(ThemeData theme, ColorScheme colorScheme) {
    final dateString =
        '${selectedDate.day.toString().padLeft(2, '0')}/${selectedDate.month.toString().padLeft(2, '0')}/${selectedDate.year}';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextButton.icon(
            onPressed: () => _selectDate(context),
            icon: const Icon(Icons.calendar_today_outlined, size: 18),
            label: Text(dateString),
            style: TextButton.styleFrom(
              foregroundColor: colorScheme.primary,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
            ),
          ),
          TextField(
            controller: titleController,
            textCapitalization: TextCapitalization.sentences,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: colorScheme.onSurface,
            ),
            decoration: InputDecoration(
              hintText: 'Título de la entrada',
              hintStyle: theme.textTheme.headlineSmall?.copyWith(
                color: colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
              ),
              border: InputBorder.none,
              contentPadding: EdgeInsets.zero,
            ),
          ),

          // MOSTRAR UBICACIÓN
          if (_locationAddress != null)
            LocationDisplayWidget(
              location: _locationAddress!,
              isEditing: true,
              onRemove: () {
                setState(() => _locationAddress = null);
              },
            ),

          // MOSTRAR IMAGEN
          if (_imagePath != null)
            ImagePreviewWidget(
              imagePath: _imagePath!,
              isEditing: true,
              onRemove: () {
                setState(() => _imagePath = null);
              },
            ),

          // MOSTRAR AUDIO
          if (_audioPath != null)
            AudioPlayerWidget(
              audioPath: _audioPath!,
              isEditing: true,
              onRemove: () {
                setState(() => _audioPath = null);
              },
            ),

          const SizedBox(height: 8),
          Divider(color: colorScheme.outlineVariant.withValues(alpha: 0.5)),
          const SizedBox(height: 8),
          Expanded(
            child: TextField(
              controller: contentController,
              maxLines: null,
              expands: true,
              keyboardType: TextInputType.multiline,
              textCapitalization: TextCapitalization.sentences,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: colorScheme.onSurface,
                height: 1.6,
                fontSize: 18,
              ),
              decoration: InputDecoration(
                hintText: 'Escribe aquí lo que estás pensando...',
                hintStyle: theme.textTheme.bodyLarge?.copyWith(
                  color: colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
                  height: 1.6,
                  fontSize: 18,
                ),
                border: InputBorder.none,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
