import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/calendar_service.dart';
import '../services/settings_service.dart';
import '../widgets/app_icon.dart';
import '../widgets/glass_card.dart';
import '../widgets/live_clock.dart';
import '../utils/date_utils.dart';

/// Converter: Myanmar <-> Western, date difference/arithmetic, moon finder.
class ConverterScreen extends StatefulWidget {
  const ConverterScreen({super.key});

  @override
  State<ConverterScreen> createState() => _ConverterScreenState();
}

class _ConverterScreenState extends State<ConverterScreen> {
  DateTime _western = LiveClock.now();
  int _myYear = 1388;
  int _myMonth = 8;
  int _myDay = 8;
  String _result = '';
  DateTime _from = LiveClock.now();
  DateTime _to = LiveClock.now().add(const Duration(days: 30));
  DateTime? _moonDate;

  @override
  void initState() {
    super.initState();
    final d = CalendarService.dayFor(_western);
    _myYear = d.myanmarYear;
    _myMonth = d.myanmarMonth;
    _myDay = d.myanmarDay;
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettings>();
    final my = settings.isMyanmar;
    return Scaffold(
      appBar: AppBar(
        leading: const AppBarIcon(),
        title: Text(my ? 'ရက်ပြောင်းလဲခြင်း' : 'Date converter'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _section(my ? 'အင်္ဂလိပ် သို့ မြန်မာ' : 'Western to Myanmar'),
          GlassCard(
            padding: EdgeInsets.zero,
            child: ListTile(
              title: Text(
                formatWestern(_western),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            trailing: const Icon(Icons.calendar_today),
            onTap: () async {
              final p = await showDatePicker(
                context: context,
                initialDate: _western,
                firstDate: DateTime(1900),
                lastDate: DateTime(2200),
              );
              if (p != null) {
                setState(() {
                  _western = p;
                  final d = CalendarService.dayFor(p);
                  _myYear = d.myanmarYear;
                  _myMonth = d.myanmarMonth;
                  _myDay = d.myanmarDay;
                  _result =
                      '${d.myanmarYear} ${myanmarMonthNamesMy[d.myanmarMonth - 1]} ${d.myanmarDay} ရက်';
                });
              }
            },
            ),
          ),
          if (_result.isNotEmpty)
            GlassCard(
              child: Text(_result, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
          const Divider(),
          _section(my ? 'မြန်မာ သို့ အင်္ဂလိပ်' : 'Myanmar to Western'),
          GlassCard(
            child: Row(
              children: [
                Expanded(child: _numField(my ? 'နှစ်' : 'Year', _myYear, (v) => _myYear = v)),
              const SizedBox(width: 8),
              Expanded(child: _numField(my ? 'လ' : 'Month', _myMonth, (v) => _myMonth = v)),
              const SizedBox(width: 8),
                Expanded(child: _numField(my ? 'ရက်' : 'Day', _myDay, (v) => _myDay = v)),
              ],
            ),
          ),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: () {
              final w = CalendarService.myanmarToWestern(_myYear, _myMonth, _myDay);
              setState(() {
                _result = w == null
                    ? (my ? 'မမှန်ကန်သော ရက်စွဲ' : 'Invalid date')
                    : formatWestern(w);
              });
            },
            child: Text(my ? 'ပြောင်းလဲမည်' : 'Convert'),
          ),
          const Divider(),
          _section(my ? 'ရက်အကွာအဝေး' : 'Date difference'),
          GlassCard(
            child: Text(
              my
                  ? '${formatWestern(_from)} မှ ${formatWestern(_to)} အထိ ${daysBetween(_from, _to)} ရက်'
                  : '${daysBetween(_from, _to)} days from ${formatWestern(_from)} to ${formatWestern(_to)}',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: FilledButton.tonal(
                  onPressed: () async {
                    final p = await showDatePicker(context: context, initialDate: _from, firstDate: DateTime(1900), lastDate: DateTime(2200));
                    if (p != null) setState(() => _from = p);
                  },
                  child: Text(my ? 'မှ' : 'From'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton.tonal(
                  onPressed: () async {
                    final p = await showDatePicker(context: context, initialDate: _to, firstDate: DateTime(1900), lastDate: DateTime(2200));
                    if (p != null) setState(() => _to = p);
                  },
                  child: Text(my ? 'အထိ' : 'To'),
                ),
              ),
            ],
          ),
          const Divider(),
          _section(my ? 'လပြည့် ရှာဖွေရန်' : 'Moon phase finder'),
          FilledButton.tonal(
            onPressed: () => setState(() => _moonDate = CalendarService.nextFullMoon(LiveClock.now())),
            child: Text(my ? 'နောက်လပြည့်နေ့ ရှာမည်' : 'Find next full moon'),
          ),
          if (_moonDate != null)
            GlassCard(
              child: Text(
                formatWestern(_moonDate!),
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
        ],
      ),
    );
  }

  Widget _section(String title) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
      );

  Widget _numField(String label, int value, ValueChanged<int> onChanged) {
    return TextFormField(
      initialValue: '$value',
      keyboardType: TextInputType.number,
      decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
      onChanged: (v) {
        final n = int.tryParse(v);
        if (n != null) onChanged(n);
      },
    );
  }
}
