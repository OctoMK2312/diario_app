import 'package:diario_app/screens/create_entry_screen.dart';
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
          tempEntries.add(item);
        } else if (item is String) {
          tempEntries.add({
            'title': 'Sin título',
            'content': item,
            'date': DateTime.now().toIso8601String(),
          });
        }
      }
    }

    entries = tempEntries;
    box.put('list', entries);
  }

  String _formatDate(String isoDate) {
    try {
      final date = DateTime.parse(isoDate);
      return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
    } catch (e) {
      return 'Fecha desconocida';
    }
  }

  // NUEVO: Función separada para mostrar el diálogo de confirmación
  Future<bool> _confirmarBorrado(
    BuildContext context,
    ColorScheme colorScheme,
  ) async {
    // showDialog espera a que el usuario elija una opción y devuelve true o false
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
              onPressed: () => Navigator.pop(context, false), // Devuelve false
              child: const Text('Cancelar'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true), // Devuelve true
              style: TextButton.styleFrom(
                foregroundColor:
                    colorScheme.error, // Color rojo para indicar peligro
              ),
              child: const Text('Eliminar'),
            ),
          ],
        );
      },
    );

    // Si result es nulo (por ejemplo, si el usuario toca fuera del diálogo para cerrarlo), devolvemos false
    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(title: const Text('Mi Diario'), centerTitle: true),
      body: entries.isEmpty
          ? _buildEmptyState(theme, colorScheme)
          : ListView.builder(
              padding: const EdgeInsets.only(top: 8, bottom: 88),
              itemCount: entries.length,
              itemBuilder: (context, index) {
                final entry = entries[index];

                return Card(
                  margin: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  elevation: 0,
                  color: colorScheme.surfaceContainerLow,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                      color: colorScheme.outlineVariant,
                      width: 1,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () async {
                      final edited =
                          await Navigator.push<Map<dynamic, dynamic>>(
                            context,
                            MaterialPageRoute(
                              builder: (context) =>
                                  CreateEntryScreen(initialEntry: entry),
                            ),
                          );

                      if (edited != null) {
                        setState(() {
                          entries[index] = edited;
                        });
                        box.put('list', entries);
                      }
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  entry['title'] ?? 'Sin título',
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: colorScheme.onSurface,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              IconButton(
                                icon: Icon(
                                  Icons.delete_outline,
                                  color: colorScheme.error,
                                  size: 20,
                                ),
                                constraints: const BoxConstraints(),
                                padding: EdgeInsets.zero,
                                // ACTUALIZADO: Ahora esperamos la confirmación
                                onPressed: () async {
                                  final confirmar = await _confirmarBorrado(
                                    context,
                                    colorScheme,
                                  );

                                  if (confirmar) {
                                    setState(() {
                                      entries.removeAt(index);
                                    });
                                    box.put('list', entries);

                                    // Mostramos el aviso solo si se eliminó
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        SnackBar(
                                          content: const Text(
                                            'Entrada eliminada',
                                          ),
                                          behavior: SnackBarBehavior.floating,
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                          ),
                                        ),
                                      );
                                    }
                                  }
                                },
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _formatDate(entry['date'] ?? ''),
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            entry['content'] ?? '',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colorScheme.onSurface,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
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

  Widget _buildEmptyState(ThemeData theme, ColorScheme colorScheme) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.menu_book_rounded,
            size: 80,
            color: colorScheme.secondaryContainer,
          ),
          const SizedBox(height: 16),
          Text(
            'Aún no hay entradas',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w600,
              color: colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Toca "Escribir" para comenzar tu diario.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
