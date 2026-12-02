import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/day_note.dart';
import '../services/notes_service.dart';
import '../services/settings_service.dart';
import '../themes/app_themes.dart';
import '../widgets/glass_card.dart';
import '../utils/date_utils.dart';

/// Per-day notes: one note per date, saved locally. Shown on the
/// calendar day (dot) and in Agenda.
class NotesScreen extends StatefulWidget {
  const NotesScreen({super.key, this.initialDate});

  final DateTime? initialDate;

  @override
  State<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends State<NotesScreen> {
  final _service = const NotesService();
  List<DayNote> _notes = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    final notes = await _service.loadAll();
    if (!mounted) return;
    setState(() {
      _notes = notes;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettings>();
    final theme = themeById(settings.themeId);
    final my = settings.isMyanmar;
    return Scaffold(
      appBar: AppBar(title: Text(my ? 'မှတ်စုများ' : 'Notes')),
      body: _loading
          ? const GlassLoading()
          : _notes.isEmpty
              ? GlassEmptyState(icon: Icons.note_alt, text: my ? 'မှတ်စု မရှိသေးပါ' : 'No notes yet')
              : ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: _notes.length,
                  itemBuilder: (_, i) {
                    final n = _notes[i];
                    return Dismissible(
                      key: ValueKey(n.id),
                      background: Container(color: Colors.red),
                      onDismissed: (_) async {
                        await _service.delete(n.id);
                        _reload();
                      },
                      child: GlassCard(
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        padding: EdgeInsets.zero,
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: theme.accent,
                            child: Text(
                              '${n.date.day}',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: textOn(theme.accent),
                              ),
                            ),
                          ),
                          title: Text(
                            n.text,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            formatWestern(n.date),
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: theme.onSurface.withValues(alpha: 0.85),
                            ),
                          ),
                          onTap: () => _editNote(context, n),
                        ),
                      ),
                    );
                  },
                ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: theme.accent,
        onPressed: () => _editNote(context, null),
        child: const Icon(Icons.add),
      ),
    );
  }

  Future<void> _editNote(BuildContext context, DayNote? existing) async {
    final settings = context.read<AppSettings>();
    final my = settings.isMyanmar;
    final textCtrl = TextEditingController(text: existing?.text ?? '');
    var date = existing?.date ?? widget.initialDate ?? DateTime.now();
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => GlassAlertDialog(
          title: Text(existing == null
              ? (my ? 'မှတ်စု အသစ်' : 'New note')
              : (my ? 'မှတ်စု ပြင်ဆင်ရန်' : 'Edit note')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    my ? 'ရက်စွဲ' : 'Date',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    formatWestern(date),
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  trailing: const Icon(Icons.calendar_today),
                  onTap: () async {
                    final p = await showDatePicker(
                      context: ctx,
                      initialDate: date,
                      firstDate: DateTime(2000),
                      lastDate: DateTime(2100),
                    );
                    if (p != null) setD(() => date = p);
                  },
                ),
                TextField(
                  controller: textCtrl,
                  maxLines: 5,
                  decoration: InputDecoration(
                    labelText: my ? 'မှတ်စု' : 'Note',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(my ? 'မလုပ်တော့' : 'Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(my ? 'သိမ်းမည်' : 'Save'),
            ),
          ],
        ),
      ),
    );
    if (saved != true || textCtrl.text.trim().isEmpty) return;
    await _service.saveNote(
      DayNote(
        id: existing?.id ??
            DateTime.now().millisecondsSinceEpoch.toString(),
        date: DayNote.dayOnly(date),
        text: textCtrl.text.trim(),
      ),
    );
    _reload();
  }
}
