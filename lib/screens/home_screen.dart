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
            'Esta acción no se puede deshacer. ¿Estás seguro de que quieres borrarla?',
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
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(title: const Text('Mi Diario'), centerTitle: true),
      body: entries.isEmpty
          ? const EmptyDiaryState() // WIDGET IMPORTADO
          : ListView.builder(
              padding: const EdgeInsets.only(top: 12, bottom: 88),
              itemCount: entries.length,
              itemBuilder: (context, index) {
                final entry = entries[index];

                return DiaryEntryCard(
                  // WIDGET IMPORTADO
                  entry: entry,
                  onDelete: () async {
                    final confirmar = await _confirmarBorrado(
                      context,
                      colorScheme,
                    );
                    if (confirmar) {
                      setState(() {
                        entries.removeAt(index);
                      });
                      box.put('list', entries);

                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Entrada eliminada'),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      }
                    }
                  },
                  onTap: () async {
                    final result = await Navigator.push<Map<dynamic, dynamic>>(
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

                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Entrada eliminada'),
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        }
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
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final result = await Navigator.push<Map<dynamic, dynamic>>(
            context,
            MaterialPageRoute(builder: (context) => const CreateEntryScreen()),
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
    );
  }
}
