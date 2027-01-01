import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/cloud/supabase_config.dart';

class _Announcement {
  const _Announcement({
    required this.title,
    required this.body,
    required this.createdAt,
  });

  final String title;
  final String body;
  final DateTime? createdAt;
}

class AnnouncementsPage extends StatefulWidget {
  const AnnouncementsPage({super.key});

  @override
  State<AnnouncementsPage> createState() => _AnnouncementsPageState();
}

class _AnnouncementsPageState extends State<AnnouncementsPage> {
  late final Future<List<_Announcement>> _announcements;

  @override
  void initState() {
    super.initState();
    _announcements = _load();
  }

  Future<List<_Announcement>> _load() async {
    if (!SupabaseConfig.isConfigured) return const [];
    final rows = await Supabase.instance.client
        .from('announcements')
        .select('title,body,created_at')
        .eq('enabled', true)
        .order('created_at', ascending: false)
        .limit(50);
    return rows.map<_Announcement>((row) {
      return _Announcement(
        title: row['title']?.toString() ?? '',
        body: row['body']?.toString() ?? '',
        createdAt: DateTime.tryParse(row['created_at']?.toString() ?? ''),
      );
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('إعلانات التطبيق')),
      body: !SupabaseConfig.isConfigured
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'إعلانات التطبيق ستظهر بعد ربط الخدمة السحابية.',
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : FutureBuilder<List<_Announcement>>(
              future: _announcements,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Center(
                    child: Text('تعذر تحميل الإعلانات حاليًا.'),
                  );
                }
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                final items = snapshot.data ?? const [];
                if (items.isEmpty) {
                  return const Center(child: Text('لا توجد إعلانات جديدة.'));
                }
                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final item = items[index];
                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.title,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 8),
                            Text(item.body),
                            if (item.createdAt != null) ...[
                              const SizedBox(height: 10),
                              Text(
                                MaterialLocalizations.of(context)
                                    .formatMediumDate(item.createdAt!),
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
    );
  }
}
