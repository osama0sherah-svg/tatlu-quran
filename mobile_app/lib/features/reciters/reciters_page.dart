import 'package:flutter/material.dart';

import '../../core/audio/reciter_catalog.dart';

/// مكتبة القراء. عند اختيار قارئ نرجع إلى الشاشة السابقة ومعنا القارئ المختار.
class RecitersPage extends StatelessWidget {
  const RecitersPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('مكتبة القراء')),
      body: FutureBuilder<List<Reciter>>(
        future: ReciterCatalog.load(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _message('تعذّر تحميل قائمة القراء:\n${snapshot.error}');
          }
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final reciters = snapshot.data ?? const <Reciter>[];
          if (reciters.isEmpty) {
            return _message(
              'التلاوات قريبًا.\n'
              'ستُضاف قائمة القراء بعد التحقق من مصدر التلاوات وشروطه.',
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
                leading: const Icon(Icons.person_outline),
                title: Text(reciter.name),
                trailing: isSelected ? const Icon(Icons.check) : null,
                onTap: () async {
                  await ReciterCatalog.select(reciter);
                  Navigator.pop(context, reciter);
                },
              );
            },
          );
        },
      ),
    );
  }

  Widget _message(String text) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(text, textAlign: TextAlign.center),
      ),
    );
  }
}
