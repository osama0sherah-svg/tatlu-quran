import 'package:flutter/material.dart';

import '../../core/audio/reciter_catalog.dart';

/// مكتبة القراء من دليل MP3Quran، مع حفظ آخر قائمة تم تحميلها.
class RecitersPage extends StatefulWidget {
  const RecitersPage({super.key, this.surah});

  /// إذا حُددت سورة، نعرض فقط التسجيلات التي تحتوي عليها.
  final int? surah;

  @override
  State<RecitersPage> createState() => _RecitersPageState();
}

class _RecitersPageState extends State<RecitersPage> {
  late Future<List<Reciter>> _loading;
  final TextEditingController _searchController = TextEditingController();
  bool _searching = false;
  String _query = '';
  String _rewayahFilter = 'الكل';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _normalize(String value) {
    return value
        .toLowerCase()
        .replaceAll(RegExp(r'[\u064B-\u065F\u0670]'), '')
        .replaceAll('\u0640', '')
        .replaceAll(RegExp('[أإآ]'), 'ا')
        .replaceAll('ى', 'ي')
        .trim();
  }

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
        title: _searching
            ? TextField(
                controller: _searchController,
                autofocus: true,
                textInputAction: TextInputAction.search,
                decoration: const InputDecoration(
                  hintText: 'ابحث باسم القارئ...',
                  border: InputBorder.none,
                ),
                onChanged: (value) => setState(() => _query = value),
              )
            : const Text('مكتبة القراء'),
        actions: [
          IconButton(
            tooltip: _searching ? 'إغلاق البحث' : 'البحث عن قارئ',
            onPressed: () {
              setState(() {
                _searching = !_searching;
                _query = '';
                _searchController.clear();
              });
            },
            icon: Icon(_searching ? Icons.close : Icons.search),
          ),
          IconButton(
            tooltip: 'تحديث قائمة القراء',
            onPressed: _refresh,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: FutureBuilder<List<Reciter>>(
        future: _loading.then((items) => widget.surah == null
            ? items
            : items.where((item) => item.hasSurah(widget.surah!)).toList()),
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
          final allReciters = snapshot.data ?? const <Reciter>[];
          final rewayahOptions = allReciters
              .map((item) => item.rewayah.trim())
              .where((item) => item.isNotEmpty)
              .toSet()
              .toList()
            ..sort();
          final selectedRewayah = rewayahOptions.contains(_rewayahFilter)
              ? _rewayahFilter
              : 'الكل';
          final byRewayah = selectedRewayah == 'الكل'
              ? allReciters
              : allReciters
                  .where((item) => item.rewayah.trim() == selectedRewayah)
                  .toList(growable: false);
          final query = _normalize(_query);
          final reciters = query.isEmpty
              ? byRewayah
              : byRewayah.where((reciter) {
                  return _normalize(reciter.name).contains(query) ||
                      _normalize(reciter.rewayah).contains(query);
                }).toList(growable: false);
          if (reciters.isEmpty) {
            return _message(
              query.isNotEmpty || selectedRewayah != 'الكل'
                  ? 'لا توجد نتائج مطابقة للفلاتر الحالية.'
                  : widget.surah == null
                      ? 'لا توجد قائمة قراء محفوظة بعد. اتصل بالإنترنت لتحديث القائمة.'
                      : 'لا تتوفر تلاوات لهذه السورة في القائمة الحالية.',
              action: _refresh,
            );
          }
          return Column(
            children: [
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 4),
                child: Row(
                  children: [
                    const Text('الرواية:'),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButton<String>(
                        isExpanded: true,
                        value: selectedRewayah,
                        items: [
                          'الكل',
                          ...rewayahOptions,
                        ].map((value) {
                          return DropdownMenuItem<String>(
                            value: value,
                            child: Text(
                              value,
                              overflow: TextOverflow.ellipsis,
                            ),
                          );
                        }).toList(),
                        onChanged: (value) {
                          if (value == null) return;
                          setState(() => _rewayahFilter = value);
                        },
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView.separated(
                  itemCount: reciters.length,
                  separatorBuilder: (context, index) =>
                      const Divider(height: 1),
                  itemBuilder: (context, i) {
                    final reciter = reciters[i];
                    final isSelected =
                        ReciterCatalog.selected.value?.id == reciter.id;
                    final details = <String>[];
                    if (reciter.rewayah.trim().isNotEmpty) {
                      details.add(reciter.rewayah.trim());
                    }
                    details.add('${reciter.availableSurahCount} سورة');
                    return ListTile(
                      leading: const CircleAvatar(
                        child: Icon(Icons.person_outline),
                      ),
                      title: Text(reciter.name),
                      subtitle: Text(details.join(' • ')),
                      trailing: isSelected ? const Icon(Icons.check) : null,
                      onTap: () async {
                        await ReciterCatalog.setSelected(reciter);
                        if (!context.mounted) return;
                        Navigator.pop(context, reciter);
                      },
                    );
                  },
                ),
              ),
            ],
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
