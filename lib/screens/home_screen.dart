import 'package:diario_app/screens/create_entry_screen.dart';
import 'package:diario_app/widgets/empty_diary_state.dart';
import 'package:diario_app/widgets/diary_entry_card.dart';

import 'package:flutter/material.dart';
import 'package:hive/hive.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Box box;
  List<Map<dynamic, dynamic>> entries = [];

  // NUEVO: Un Set para llevar el control de los índices seleccionados
  final Set<int> _selectedIndices = {};

  @override
  void initState() {
    super.initState();
    box = Hive.box('entries');
    _loadEntries();
  }

  void _loadEntries() {
    final rawData = box.get('list', defaultValue: []);
    List<Map<dynamic, dynamic>> tempEntries = [];

    if (rawData is List) {
      for (var item in rawData) {
        if (item is Map) {
          if (!item.containsKey('mood')) {
            item['mood'] = '😐';
          }
          tempEntries.add(item);
        } else if (item is String) {
          tempEntries.add({
            'title': 'Sin título',
            'content': item,
            'date': DateTime.now().toIso8601String(),
            'mood': '😐',
          });
        }
      }
    }

    entries = tempEntries;
    box.put('list', entries);
  }

  // NUEVO: Función para alternar la selección de una nota
  void _toggleSelection(int index) {
    setState(() {
      if (_selectedIndices.contains(index)) {
        _selectedIndices.remove(index);
      } else {
        _selectedIndices.add(index);
      }
    });
  }

  // NUEVO: Función para borrar todas las notas seleccionadas
  Future<void> _deleteSelectedEntries(ColorScheme colorScheme) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(
            _selectedIndices.length == 1
                ? '¿Eliminar entrada?'
                : '¿Eliminar ${_selectedIndices.length} entradas?',
          ),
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

    if (confirmar == true && context.mounted) {
      setState(() {
        // Para borrar múltiples elementos de una lista sin desordenar los índices,
        // debemos borrarlos de atrás hacia adelante (de mayor a menor)
        final sortedIndices = _selectedIndices.toList()
          ..sort((a, b) => b.compareTo(a));

        for (int i in sortedIndices) {
          entries.removeAt(i);
        }
        _selectedIndices.clear(); // Limpiamos la selección
      });
      box.put('list', entries);

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Entradas eliminadas'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final bool isSelectionMode =
        _selectedIndices.isNotEmpty; // ¿Estamos en modo selección?

    // Usamos PopScope para que, si el usuario presiona el botón "Atrás" del celular
    // mientras hay notas seleccionadas, solo se deseleccionen en lugar de salir de la app.
    return PopScope(
      canPop: !isSelectionMode,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (isSelectionMode) {
          setState(() => _selectedIndices.clear());
        }
      },
      child: Scaffold(
        backgroundColor: colorScheme.surface,

        // --- APPBAR DINÁMICO ---
        appBar: isSelectionMode
            ? AppBar(
                // Diseño cuando hay notas seleccionadas
                backgroundColor: colorScheme.surfaceContainerHighest,
                leading: IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => setState(
                    () => _selectedIndices.clear(),
                  ), // Botón X para cancelar
                ),
                title: Text(
                  '${_selectedIndices.length} seleccionada${_selectedIndices.length > 1 ? 's' : ''}',
                ),
                actions: [
                  IconButton(
                    icon: Icon(Icons.delete, color: colorScheme.error),
                    onPressed: () => _deleteSelectedEntries(
                      colorScheme,
                    ), // Botón de Papelera General
                  ),
                ],
              )
            : AppBar(
                // Diseño normal
                title: const Text('Mi Diario'),
                centerTitle: true,
              ),

        body: entries.isEmpty
            ? const EmptyDiaryState()
            : ListView.builder(
                padding: const EdgeInsets.only(top: 12, bottom: 88),
                itemCount: entries.length,
                itemBuilder: (context, index) {
                  final entry = entries[index];
                  final isSelected = _selectedIndices.contains(index);

                  return DiaryEntryCard(
                    entry: entry,
                    isSelected: isSelected, // Le pasamos el estado a la tarjeta
                    onLongPress: () => _toggleSelection(
                      index,
                    ), // Mantenemos presionado para seleccionar
                    onTap: () async {
                      // Si ya estamos en "Modo Selección", un toque normal también selecciona
                      if (isSelectionMode) {
                        _toggleSelection(index);
                        return;
                      }

                      // Si NO estamos seleccionando, el toque normal abre la nota
                      final result =
                          await Navigator.push<Map<dynamic, dynamic>>(
                            context,
                            MaterialPageRoute(
                              builder: (context) =>
                                  CreateEntryScreen(initialEntry: entry),
                            ),
                          );

                      if (result != null) {
                        if (result['action'] == 'delete') {
                          setState(() {
                            entries.removeAt(index);
                          });
                          box.put('list', entries);
                        } else {
                          setState(() {
                            entries[index] = result;
                          });
                          box.put('list', entries);
                        }
                      }
                    },
                  );
                },
              ),

        // Ocultamos el botón flotante si estamos seleccionando notas para no estorbar
        floatingActionButton: isSelectionMode
            ? null
            : FloatingActionButton.extended(
                onPressed: () async {
                  final result = await Navigator.push<Map<dynamic, dynamic>>(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const CreateEntryScreen(),
                    ),
                  );

                  if (result != null) {
                    setState(() {
                      entries.insert(0, result);
                    });
                    box.put('list', entries);
                  }
                },
                icon: const Icon(Icons.edit_outlined),
                label: const Text('Escribir'),
              ),
      ),
    );
  }
}
