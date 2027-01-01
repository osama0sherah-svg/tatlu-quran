import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AdminMobilePage extends StatefulWidget {
  const AdminMobilePage({super.key});

  @override
  State<AdminMobilePage> createState() => _AdminMobilePageState();
}

class _AdminMobilePageState extends State<AdminMobilePage> {
  late final String _role;
  List<Map<String, dynamic>> _items = const [];
  bool _loading = true;
  String? _error;

  bool get _canManageAnnouncements => const {
        'owner',
        'admin',
        'app_manager',
        'content_manager',
      }.contains(_role);

  bool get _canReadAudit => const {
        'owner',
        'admin',
        'app_manager',
        'auditor',
      }.contains(_role);

  @override
  void initState() {
    super.initState();
    _role = Supabase.instance.client.auth.currentUser?.appMetadata['role']
            as String? ??
        '';
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final table = _canReadAudit && !_canManageAnnouncements
          ? 'admin_audit_log'
          : 'announcements';
      final result = await Supabase.instance.client
          .from(table)
          .select()
          .order('created_at', ascending: false)
          .limit(100);
      if (!mounted) return;
      setState(() {
        _items = List<Map<String, dynamic>>.from(result);
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = 'تعذر تحميل البيانات: $error';
        _loading = false;
      });
    }
  }

  Future<void> _createAnnouncement() async {
    final title = TextEditingController();
    final body = TextEditingController();
    final values = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('إشعار جديد'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: title,
                decoration: const InputDecoration(labelText: 'العنوان'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: body,
                minLines: 3,
                maxLines: 5,
                decoration: const InputDecoration(labelText: 'نص الإشعار'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(
              dialogContext,
              title.text.trim().isNotEmpty && body.text.trim().isNotEmpty,
            ),
            child: const Text('نشر'),
          ),
        ],
      ),
    );
    if (values != true || !mounted) {
      title.dispose();
      body.dispose();
      return;
    }
    try {
      await Supabase.instance.client.from('announcements').insert({
        'title': title.text.trim(),
        'body': body.text.trim(),
        'enabled': true,
      });
      title.dispose();
      body.dispose();
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم نشر الإشعار.')),
        );
      }
    } catch (error) {
      title.dispose();
      body.dispose();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذر نشر الإشعار: $error')),
        );
      }
    }
  }

  Future<void> _toggleAnnouncement(Map<String, dynamic> item) async {
    try {
      await Supabase.instance.client
          .from('announcements')
          .update({
            'enabled': !(item['enabled'] as bool? ?? false),
            'updated_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('id', item['id']);
      await _load();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذر تحديث الإشعار: $error')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auditOnly = _canReadAudit && !_canManageAnnouncements;
    return Scaffold(
      appBar: AppBar(title: const Text('إدارة تَتْلُو')),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Card(
              child: ListTile(
                leading: const Icon(Icons.admin_panel_settings_outlined),
                title: const Text('صلاحية الحساب'),
                subtitle: Text(_role),
                trailing: const Icon(Icons.verified_user_outlined),
              ),
            ),
            const SizedBox(height: 12),
            if (_canManageAnnouncements)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: FilledButton.icon(
                  onPressed: _createAnnouncement,
                  icon: const Icon(Icons.add_alert_outlined),
                  label: const Text('إنشاء إشعار'),
                ),
              ),
            if (auditOnly)
              Text('آخر أنشطة الإدارة', style: Theme.of(context).textTheme.titleMedium)
            else
              Text('إشعارات التطبيق', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            if (_loading)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_error != null)
              Text(_error!, textAlign: TextAlign.center)
            else if (_items.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Text('لا توجد سجلات لعرضها.', textAlign: TextAlign.center),
              )
            else
              ..._items.map((item) {
                if (auditOnly) {
                  return Card(
                    child: ListTile(
                      title: Text(item['action']?.toString() ?? 'عملية'),
                      subtitle: Text(
                        '${item['entity_type'] ?? ''} · ${item['created_at'] ?? ''}',
                      ),
                    ),
                  );
                }
                final enabled = item['enabled'] as bool? ?? false;
                return Card(
                  child: ListTile(
                    title: Text(item['title']?.toString() ?? ''),
                    subtitle: Text(item['body']?.toString() ?? ''),
                    trailing: _canManageAnnouncements
                        ? Switch(
                            value: enabled,
                            onChanged: (_) => _toggleAnnouncement(item),
                          )
                        : null,
                  ),
                );
              }),
            const SizedBox(height: 16),
            const Text(
              'تظل صلاحيات الإدارة مفروضة من قاعدة البيانات. هذه الشاشة للمهام السريعة فقط؛ الإدارة الكاملة من لوحة الويب.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
