import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'progress.dart';
import 'reminder.dart';
import 'theme.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final p = AppScope.progressOf(context);
    final t = Theme.of(context).textTheme;
    Widget heading(String s) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 4),
      child: Text(s, style: t.titleMedium!.copyWith(color: Tones.primary)),
    );
    return Scaffold(
      appBar: AppBar(title: Text('Sozlamalar', style: t.titleLarge)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620),
          child: ListView(
            children: [
              heading('Takrorlash'),
              ListTile(
                title: const Text('Kunlik yangi kartalar soni'),
                trailing: DropdownButton<int>(
                  value: p.newPerDay,
                  underline: const SizedBox.shrink(),
                  items: [
                    for (final n in {
                      0,
                      5,
                      10,
                      15,
                      20,
                      30,
                      p.newPerDay,
                    }.toList()..sort())
                      DropdownMenuItem(value: n, child: Text('$n')),
                  ],
                  onChanged: (n) => p.updateSettings(() => p.newPerDay = n!),
                ),
              ),
              SwitchListTile(
                title: const Text('Toʻrtta javob tugmasi'),
                subtitle: const Text('Unutdim, Qiyin, Yaxshi, Oson'),
                value: p.fourButtons,
                onChanged: (v) => p.updateSettings(() => p.fourButtons = v),
              ),
              SwitchListTile(
                title: const Text('Ruscha tarjimasini koʻrsatish'),
                value: p.showRussian,
                onChanged: (v) => p.updateSettings(() => p.showRussian = v),
              ),
              heading('Eslatma'),
              const ReminderTiles(),
              heading('Zaxira nusxa'),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  'Natijalaringiz faqat shu telefonda saqlanadi. Telefonni '
                  'almashtirishdan oldin zaxira nusxa oling.',
                ),
              ),
              ListTile(
                leading: const Icon(Icons.save_alt),
                title: const Text('Nusxani saqlash'),
                onTap: () => _export(context, p),
              ),
              ListTile(
                leading: const Icon(Icons.restore),
                title: const Text('Nusxadan tiklash'),
                onTap: () => _import(context, p),
              ),
              heading('Ilova haqida'),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  'Boʻgʻin — mustaqil ilova. U hech qanday davlat muassasasi '
                  'yoki darslik bilan bogʻliq emas. Ovozlar sunʼiy intellekt '
                  'yordamida yaratilgan.',
                ),
              ),
              ListTile(
                leading: const Icon(Icons.description_outlined),
                title: const Text('Manbalar va litsenziyalar'),
                onTap: () => showLicensePage(
                  context: context,
                  applicationName: 'Boʻgʻin',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _say(BuildContext context, String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _export(BuildContext context, Progress p) async {
    try {
      final day = DateTime.now().toIso8601String().substring(0, 10);
      final saved = await FilePicker.saveFile(
        fileName: 'bogin-$day.json',
        bytes: await p.exportBackup(),
        mimeType: 'application/json',
      );
      if (saved != null && context.mounted) _say(context, 'Nusxa saqlandi.');
    } catch (_) {
      if (context.mounted) _say(context, 'Nusxani saqlab boʻlmadi.');
    }
  }

  Future<void> _import(BuildContext context, Progress p) async {
    try {
      final file = await FilePicker.pickFile();
      if (file == null || !context.mounted) return;
      final sure = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('Nusxadan tiklansinmi?'),
          content: const Text(
            'Shu telefondagi hozirgi natijalar oʻrniga nusxadagi natijalar yoziladi.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Bekor qilish'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Tiklash'),
            ),
          ],
        ),
      );
      if (sure != true) return;
      await p.importBackup(await file.readAsBytes());
      if (context.mounted) _say(context, 'Natijalar tiklandi.');
    } on BackupFormatException {
      if (context.mounted) {
        _say(context, 'Bu fayl Boʻgʻin zaxira nusxasi emas.');
      }
    } catch (_) {
      if (context.mounted) _say(context, 'Faylni ochib boʻlmadi.');
    }
  }
}
