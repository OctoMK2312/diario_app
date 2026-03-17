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
  List<String> entries = [];

  @override
  void initState() {
    super.initState();
    box = Hive.box('entries');
    entries = List<String>.from(box.get('list', defaultValue: []));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Mi Diario')),
      body: entries.isEmpty
          ? Center(child: Text('no hay entradas aún'))
          : ListView.builder(
              itemCount: entries.length,
              itemBuilder: (context, index) {
                return ListTile(
                  title: Text(entries[index]),
                  trailing: IconButton(
                    icon: Icon(Icons.delete, color: Colors.red),
                    onPressed: () {
                      setState(() {
                        entries.removeAt(index);
                      });
                      box.put('list', entries);
                    },
                  ),
                  onTap: () async {
                    final edited = await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>
                            CreateEntryScreen(initialText: entries[index]),
                      ),
                    );

                    if (edited != null) {
                      setState(() {
                        entries[index] = edited;
                      });
                      box.put('list', entries);
                    }
                  },
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => CreateEntryScreen()),
          );
          if (result != null) {
            setState(() {
              entries.add(result);
            });
            box.put('list', entries);
          }
        },
        child: Icon(Icons.add),
      ),
    );
  }
}
