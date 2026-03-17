import 'package:flutter/material.dart';

class CreateEntryScreen extends StatefulWidget {
  const CreateEntryScreen({super.key, this.initialText});
  final String? initialText;

  @override
  State<CreateEntryScreen> createState() => _CreateEntryScreenState();
}

class _CreateEntryScreenState extends State<CreateEntryScreen> {
  final controller = TextEditingController();

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    if (widget.initialText != null) {
      controller.text = widget.initialText!;
    }
  }

  @override
  Widget build(BuildContext context) {
    final texto = controller.text.trim();
    final isEmpty = texto.isEmpty;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.initialText == null ? 'Nueva Entrada' : 'Editar Entrada',
        ),
        actions: [
          IconButton(
            onPressed: isEmpty
                ? null
                : () {
                    Navigator.pop(context, texto);
                  },
            icon: const Icon(Icons.save),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: TextField(
          maxLines: null,
          expands: true,
          controller: controller,
          onChanged: (value) => setState(() {}),
          decoration: const InputDecoration(
            hintText: 'Escribe aquí tu entrada...',
            border: OutlineInputBorder(),
          ),
        ),
      ),
    );
  }
}
