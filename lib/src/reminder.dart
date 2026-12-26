import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'progress.dart';

/// The daily reminder. Android rings it (Reminder.kt); this tells it when.
abstract final class Reminder {
  static const _channel = MethodChannel('bogin/reminder');

  /// Hands the hour and the next review to Android now and after every change.
  static void follow(Progress p) {
    void send() => _call<void>('set', {
      'hour': p.reminderHour,
      'from': p.waitingFrom?.millisecondsSinceEpoch,
    });
    p.addListener(send);
    send();
  }

  static Future<bool> allowed() async => await _call('allowed') ?? false;

  /// Shows Android's permission question if it may still be asked.
  static Future<bool> ask() async => await _call('ask') ?? false;

  static Future<void> openSettings() => _call<void>('openSettings');

  /// Null where there is no Android side: tests and the web preview.
  static Future<T?> _call<T>(String method, [Object? args]) async {
    try {
      return await _channel.invokeMethod<T>(method, args);
    } on MissingPluginException {
      return null;
    }
  }
}

/// The reminder's switch and hour on the settings page.
class ReminderTiles extends StatefulWidget {
  const ReminderTiles({super.key});

  @override
  State<ReminderTiles> createState() => _ReminderTilesState();
}

class _ReminderTilesState extends State<ReminderTiles> {
  bool _allowed = true;
  late final AppLifecycleListener _resume;

  @override
  void initState() {
    super.initState();
    // The learner may come back from the phone's settings.
    _resume = AppLifecycleListener(onResume: _check);
    _check();
  }

  @override
  void dispose() {
    _resume.dispose();
    super.dispose();
  }

  Future<void> _check() async {
    final ok = await Reminder.allowed();
    if (mounted) setState(() => _allowed = ok);
  }

  Future<void> _switch(Progress p, bool on) async {
    if (!on) return p.updateSettings(() => p.reminderHour = null);
    final ok = await Reminder.ask();
    if (!mounted) return;
    setState(() => _allowed = ok);
    if (ok) return p.updateSettings(() => p.reminderHour = 20);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Bildirishnomalarga ruxsat berilmagan.'),
        action: SnackBarAction(
          label: 'Sozlamalar',
          onPressed: Reminder.openSettings,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = AppScope.progressOf(context);
    final hour = p.reminderHour;
    return Column(
      children: [
        SwitchListTile(
          title: const Text('Kunlik eslatma'),
          subtitle: const Text(
            'Kuniga bir marta, takrorlash uchun kartalar boʻlsagina',
          ),
          value: hour != null,
          onChanged: (on) => _switch(p, on),
        ),
        if (hour != null && _allowed)
          ListTile(
            title: const Text('Eslatma vaqti'),
            subtitle: const Text('Bir soatgacha kechikishi mumkin'),
            trailing: DropdownButton<int>(
              value: hour,
              underline: const SizedBox.shrink(),
              items: [
                for (var h = 0; h < 24; h++)
                  DropdownMenuItem(
                    value: h,
                    child: Text('${'$h'.padLeft(2, '0')}:00'),
                  ),
              ],
              onChanged: (h) => p.updateSettings(() => p.reminderHour = h),
            ),
          ),
        if (hour != null && !_allowed)
          ListTile(
            leading: const Icon(Icons.notifications_off_outlined),
            title: const Text('Bildirishnomalarga ruxsat berilmagan'),
            subtitle: const Text('Telefon sozlamalarida ruxsat bering'),
            onTap: Reminder.openSettings,
          ),
      ],
    );
  }
}
