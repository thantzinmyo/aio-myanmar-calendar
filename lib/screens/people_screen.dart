import 'package:flutter/material.dart';
import 'package:myanmar_calendar_dart/myanmar_calendar_dart.dart';
import 'package:provider/provider.dart';

import '../services/day_types.dart';
import '../services/people_service.dart';
import '../services/settings_service.dart';
import '../themes/app_themes.dart';
import '../utils/date_utils.dart';
import '../widgets/glass_card.dart';
import '../widgets/live_clock.dart';

/// People: birthdays, ages and birth signs (reference: the mCal Views
/// hub "People — Birthdays, ages and birth signs"). Local only: names
/// and birth dates live in SharedPreferences, never uploaded.
/// Birth sign = the weekday of birth + the Mahabote of that day.
class PeopleScreen extends StatefulWidget {
  const PeopleScreen({super.key});

  @override
  State<PeopleScreen> createState() => _PeopleScreenState();
}

class _PeopleScreenState extends State<PeopleScreen> {
  final _service = const PeopleService();
  List<Person> _people = <Person>[];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    final people = await _service.loadAll();
    if (!mounted) return;
    setState(() {
      _people = people;
      _loading = false;
    });
  }

  /// The Mahabote of the birth day, in Burmese.
  String _birthMahabote(Person person) {
    final complete = MyanmarCalendar.getCompleteDateFor(
      person.birthDate.year,
      person.birthDate.month,
      person.birthDate.day,
    );
    return burmeseDayType(complete.astro.mahabote);
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettings>();
    final theme = themeById(settings.themeId);
    final my = settings.isMyanmar;
    final now = LiveClock.now();
    return Scaffold(
      appBar: AppBar(
        title: Text(my ? 'လူများ' : 'People'),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _editPerson(context, null, my),
        tooltip: my ? 'လူအသစ် ထည့်ရန်' : 'Add a person',
        child: const Icon(Icons.person_add),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _people.isEmpty
              ? Center(
                  child: Text(
                    my
                        ? 'မွေးနေ့ မှတ်ထားသူ မရှိသေးပါ'
                        : 'No birthdays saved yet',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: _people.length,
                  itemBuilder: (context, i) {
                    final person = _people[i];
                    final age = person.ageOn(now);
                    final days = person.daysUntilBirthday(now);
                    final next = person.nextBirthdayFrom(now);
                    final sign =
                        '${burmeseWeekdayName(person.birthDate)} | ${_birthMahabote(person)}';
                    final when = days == 0
                        ? (my ? 'ဒီနေ့ မွေးနေ့!' : 'Birthday today!')
                        : my
                            ? '${formatWestern(next)} | $days ရက် လိုသေးတယ်'
                            : '${formatWestern(next)} | in $days days';
                    final tile = ListTile(
                      leading: CircleAvatar(
                        backgroundColor: theme.accent,
                        child: Text(
                          person.name.isEmpty
                              ? '?'
                              : person.name.characters.first,
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: textOn(theme.accent),
                          ),
                        ),
                      ),
                      title: Text(
                        person.name,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        my
                            ? 'အသက် $age နှစ် | $sign\n$when'
                            : 'Age $age | $sign\n$when',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: theme.onSurface.withValues(alpha: 0.85),
                        ),
                      ),
                      isThreeLine: true,
                      trailing: Icon(
                        Icons.chevron_right,
                        color: theme.onSurface.withValues(alpha: 0.5),
                      ),
                      onTap: () => _editPerson(context, person, my),
                    );
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: GlassCard(padding: EdgeInsets.zero, child: tile),
                    );
                  },
                ),
    );
  }

  Future<void> _editPerson(
    BuildContext context,
    Person? existing,
    bool my,
  ) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final noteCtrl = TextEditingController(text: existing?.note ?? '');
    var birthDate = existing?.birthDate ?? DateTime(2000, 1, 1);
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(
                existing == null
                    ? (my ? 'လူအသစ်' : 'New person')
                    : (my ? 'ပြင်ဆင်ရန်' : 'Edit person'),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nameCtrl,
                      decoration: InputDecoration(
                        labelText: my ? 'အမည်' : 'Name',
                      ),
                    ),
                    const SizedBox(height: 12),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(my ? 'မွေးနေ့' : 'Birthday'),
                      subtitle: Text(formatWestern(birthDate)),
                      trailing: const Icon(Icons.calendar_today),
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: birthDate,
                          firstDate: DateTime(1900),
                          lastDate: LiveClock.now(),
                        );
                        if (picked != null) {
                          setDialogState(() => birthDate = picked);
                        }
                      },
                    ),
                    TextField(
                      controller: noteCtrl,
                      decoration: InputDecoration(
                        labelText: my ? 'မှတ်ချက်' : 'Note',
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                if (existing != null)
                  TextButton(
                    onPressed: () async {
                      await _service.delete(existing.id);
                      if (dialogContext.mounted) {
                        Navigator.of(dialogContext).pop('delete');
                      }
                    },
                    child: Text(
                      my ? 'ဖျက်မယ်' : 'Delete',
                      style: const TextStyle(color: Colors.red),
                    ),
                  ),
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: Text(my ? 'မလုပ်ပါ' : 'Cancel'),
                ),
                FilledButton(
                  onPressed: () {
                    if (nameCtrl.text.trim().isEmpty) return;
                    Navigator.of(dialogContext).pop('save');
                  },
                  child: Text(my ? 'သိမ်းမယ်' : 'Save'),
                ),
              ],
            );
          },
        );
      },
    );
    if (result == 'delete') {
      await _reload();
      return;
    }
    if (result != 'save') return;
    final person = Person(
      id: existing?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
      name: nameCtrl.text.trim(),
      birthDate: Person.dayOnly(birthDate),
      note: noteCtrl.text.trim(),
    );
    if (existing == null) {
      await _service.add(person);
    } else {
      await _service.update(person);
    }
    await _reload();
  }
}
