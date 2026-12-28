import 'dart:convert';

import '../storage/local_store.dart';

class KhatmaDay {
  const KhatmaDay({
    required this.date,
    required this.fromPage,
    required this.toPage,
  });

  final String date;
  final int fromPage;
  final int toPage;

  Map<String, dynamic> toJson() => {
        'date': date,
        'from': fromPage,
        'to': toPage,
      };

  factory KhatmaDay.fromJson(Map<String, dynamic> json) {
    return KhatmaDay(
      date: json['date'] as String? ?? '',
      fromPage: json['from'] is int ? json['from'] as int : 0,
      toPage: json['to'] is int ? json['to'] as int : 0,
    );
  }
}

class KhatmaStore {
  KhatmaStore._();

  static const _historyKey = 'khatma_history_v1';
  static const _reminderHourKey = 'khatma_reminder_hour_v1';
  static const _reminderMinuteKey = 'khatma_reminder_minute_v1';

  static List<KhatmaDay> history() {
    final raw = LocalStore.getString(_historyKey);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return decoded
          .whereType<Map>()
          .map((item) =>
              KhatmaDay.fromJson(item.cast<String, dynamic>()))
          .toList(growable: false);
    } catch (_) {
      return const [];
    }
  }

  static Future<void> addDay(int fromPage, int toPage) async {
    final now = DateTime.now();
    final date = '${now.year.toString().padLeft(4, '0')}-'
        '${now.month.toString().padLeft(2, '0')}-'
        '${now.day.toString().padLeft(2, '0')}';
    final entries = history();
    final index = entries.indexWhere((entry) => entry.date == date);
    final updated = List<KhatmaDay>.from(entries);
    final entry = KhatmaDay(
      date: date,
      fromPage: fromPage,
      toPage: toPage,
    );
    if (index >= 0) {
      updated[index] = entry;
    } else {
      updated.add(entry);
    }
    updated.sort((a, b) => b.date.compareTo(a.date));
    await LocalStore.setString(
      _historyKey,
      jsonEncode(updated.take(60).map((entry) => entry.toJson()).toList()),
    );
  }

  static Future<void> setReminder(int hour, int minute) async {
    await LocalStore.setInt(_reminderHourKey, hour);
    await LocalStore.setInt(_reminderMinuteKey, minute);
  }

  static int? reminderHour() => LocalStore.getInt(_reminderHourKey);
  static int? reminderMinute() => LocalStore.getInt(_reminderMinuteKey);

  static Future<void> clearReminder() async {
    await LocalStore.remove(_reminderHourKey);
    await LocalStore.remove(_reminderMinuteKey);
  }

  static Future<void> clearHistory() async {
    await LocalStore.remove(_historyKey);
  }
}
