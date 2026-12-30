import 'package:flutter/material.dart';

import '../../core/notifications/daily_reminder_service.dart';
import '../../core/storage/local_store.dart';

class DailyReminderPage extends StatefulWidget {
  const DailyReminderPage({super.key});

  @override
  State<DailyReminderPage> createState() => _DailyReminderPageState();
}

class _DailyReminderPageState extends State<DailyReminderPage> {
  static const String _enabledKey = 'tatlu_daily_wird_reminder_enabled_v1';
  static const String _minuteKey = 'tatlu_daily_wird_reminder_minute_v1';

  late bool _enabled;
  late TimeOfDay _time;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _enabled = (LocalStore.getInt(_enabledKey) ?? 0) == 1;
    final minute = (LocalStore.getInt(_minuteKey) ?? 20 * 60).clamp(0, 1439);
    _time = TimeOfDay(hour: minute ~/ 60, minute: minute % 60);
  }

  Future<void> _saveTime() async {
    await LocalStore.setInt(_minuteKey, _time.hour * 60 + _time.minute);
  }

  Future<void> _toggle(bool value) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      if (value) {
        await DailyReminderService.scheduleDaily(_time);
        await LocalStore.setInt(_enabledKey, 1);
      } else {
        await DailyReminderService.cancelDaily();
        await LocalStore.setInt(_enabledKey, 0);
      }
      if (!mounted) return;
      setState(() => _enabled = value);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(value ? 'تم تفعيل تذكير الورد اليومي.' : 'تم إيقاف التذكير.'),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذر تحديث التذكير: $error')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _chooseTime() async {
    final selected = await showTimePicker(
      context: context,
      initialTime: _time,
      helpText: 'حدد موعد الورد اليومي',
    );
    if (selected == null || !mounted) return;
    setState(() => _time = selected);
    await _saveTime();
    if (_enabled) {
      try {
        await DailyReminderService.scheduleDaily(_time);
      } catch (error) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذر تحديث موعد التذكير: $error')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('تذكير الورد اليومي')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Card(
            child: SwitchListTile(
              value: _enabled,
              onChanged: _busy ? null : _toggle,
              title: const Text('تفعيل التذكير اليومي'),
              subtitle: const Text('ينبهك التطبيق في الموعد الذي تختاره.'),
              secondary: const Icon(Icons.notifications_active_outlined),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: const Icon(Icons.schedule),
              title: const Text('موعد التذكير'),
              subtitle: Text(_time.format(context)),
              trailing: const Icon(Icons.edit_outlined),
              onTap: _chooseTime,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'يعمل التذكير محليًا على هذا الجهاز ولا يحتاج إلى حساب أو اتصال بالإنترنت. قد يتأخر التنبيه قليلًا بسبب إعدادات توفير الطاقة في الهاتف.',
            style: Theme.of(context).textTheme.bodySmall,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
