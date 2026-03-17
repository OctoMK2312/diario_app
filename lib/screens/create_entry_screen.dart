import 'package:flutter/material.dart';

class CreateEntryScreen extends StatefulWidget {
  const CreateEntryScreen({super.key, this.initialEntry});
  final Map<dynamic, dynamic>? initialEntry;

  @override
  State<CreateEntryScreen> createState() => _CreateEntryScreenState();
}

class _CreateEntryScreenState extends State<CreateEntryScreen> {
  late final TextEditingController titleController;
  late final TextEditingController contentController;

  // Nueva variable para almacenar la fecha seleccionada
  late DateTime selectedDate;

  @override
  void initState() {
    super.initState();
    titleController = TextEditingController(
      text: widget.initialEntry?['title'] ?? '',
    );
    contentController = TextEditingController(
      text: widget.initialEntry?['content'] ?? '',
    );

    // Si estamos editando y hay una fecha guardada, la cargamos.
    // Si es una nota nueva, usamos la fecha de hoy.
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
    super.dispose();
  }

  // Función que abre el calendario de Material 3
  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime(2000), // Fecha mínima permitida
      lastDate: DateTime(2100), // Fecha máxima permitida
    );

    // Si el usuario seleccionó una fecha y es diferente a la actual, actualizamos
    if (picked != null && picked != selectedDate) {
      setState(() {
        selectedDate = picked;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    // Formateamos la fecha para mostrarla en el botón (ej: 17/03/2026)
    final dateString =
        '${selectedDate.day.toString().padLeft(2, '0')}/${selectedDate.month.toString().padLeft(2, '0')}/${selectedDate.year}';

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: Text(
          widget.initialEntry == null ? 'Nueva Entrada' : 'Editar Entrada',
        ),
        centerTitle: true,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12.0),
            child: FilledButton.tonal(
              onPressed: () {
                final title = titleController.text.trim();
                final content = contentController.text.trim();

                if (content.isNotEmpty) {
                  Navigator.pop(context, {
                    'title': title.isEmpty ? 'Sin título' : title,
                    'content': content,
                    // Guardamos la fecha seleccionada en formato texto
                    'date': selectedDate.toIso8601String(),
                  });
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('El contenido no puede estar vacío'),
                    ),
                  );
                }
              },
              child: const Text('Guardar'),
            ),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Botón para seleccionar la fecha
            TextButton.icon(
              onPressed: () => _selectDate(context),
              icon: const Icon(Icons.calendar_today_outlined, size: 18),
              label: Text(dateString),
              style: TextButton.styleFrom(
                foregroundColor: colorScheme.primary,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
              ),
            ),

            // Campo para el Título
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

            const SizedBox(height: 8),
            Divider(color: colorScheme.outlineVariant.withValues(alpha: 0.5)),
            const SizedBox(height: 8),

            // Campo para el Contenido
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
      ),
    );
  }
}
