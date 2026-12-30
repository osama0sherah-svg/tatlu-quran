import 'package:flutter/material.dart';

import '../../core/audio/reciter_catalog.dart';

/// مكتبة القراء من دليل MP3Quran، مع حفظ آخر قائمة تم تحميلها.
class RecitersPage extends StatefulWidget {
  const RecitersPage({super.key});

  @override
  State<RecitersPage> createState() => _RecitersPageState();
}

class _RecitersPageState extends State<RecitersPage> {
  late Future<List<Reciter>> _loading;

  @override
  void initState() {
    super.initState();
    _loading = ReciterCatalog.load();
  }

  Future<void> _refresh() async {
    setState(() => _loading = ReciterCatalog.load(refresh: true));
    await _loading;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('مكتبة القراء'),
        actions: [
          IconButton(
            tooltip: 'تحديث قائمة القراء',
            onPressed: _refresh,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: FutureBuilder<List<Reciter>>(
        future: _loading,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _message(
              'تعذّر تحميل قائمة القراء. تحقق من اتصال الإنترنت ثم أعد المحاولة.',
              action: _refresh,
            );
          }
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final reciters = snapshot.data ?? const <Reciter>[];
          if (reciters.isEmpty) {
            return _message(
              'لا توجد قائمة قراء محفوظة بعد. اتصل بالإنترنت لتحديث القائمة.',
              action: _refresh,
            );
          }
          return ListView.separated(
            itemCount: reciters.length,
            separatorBuilder: (context, index) => const Divider(height: 1),
            itemBuilder: (context, i) {
              final reciter = reciters[i];
              final isSelected =
                  ReciterCatalog.selected.value?.id == reciter.id;
              return ListTile(
                leading: const CircleAvatar(
                  child: Icon(Icons.person_outline),
                ),
                title: Text(reciter.name),
                subtitle: reciter.rewayah.isEmpty
                    ? null
                    : Text(reciter.rewayah),
                trailing: isSelected ? const Icon(Icons.check) : null,
                onTap: () {
                  ReciterCatalog.selected.value = reciter;
                  Navigator.pop(context, reciter);
                },
              );
            },
          );
        },
      ),
    );
  }

  Widget _message(String text, {required VoidCallback action}) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(text, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: action,
              icon: const Icon(Icons.refresh),
              label: const Text('إعادة المحاولة'),
            ),
          ],
        ),
      ),
    );
  }
}
