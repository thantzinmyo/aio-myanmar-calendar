// People: birthdays, ages and birth signs — stored locally only.
// (Reference: the mCal Views hub "People — Birthdays, ages and birth
// signs". Original implementation; the storage pattern mirrors
// NotesService: one JSON list in SharedPreferences.)

import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

const String kPeopleStorageKey = 'aio_calendar_people_v1';

/// Full Burmese weekday names, Monday first (DateTime.weekday: Mon=1).
const List<String> burmeseWeekdayNames = <String>[
  'တနင်္လာ',
  'အင်္ဂါ',
  'ဗုဒ္ဓဟူး',
  'ကြာသပတေး',
  'သောကြာ',
  'စနေ',
  'တနင်္ဂနွေ',
];

String burmeseWeekdayName(DateTime d) => burmeseWeekdayNames[d.weekday - 1];

bool _isLeapYear(int year) =>
    year % 4 == 0 && (year % 100 != 0 || year % 400 == 0);

/// One person: a name and a birth date. Feb 29 birthdays are
/// celebrated on Feb 28 in non-leap years.
class Person {
  final String id;
  final String name;
  final DateTime birthDate; // day only
  final String note;

  const Person({
    required this.id,
    required this.name,
    required this.birthDate,
    this.note = '',
  });

  static DateTime dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  /// Whole years completed on [on].
  int ageOn(DateTime on) {
    final o = dayOnly(on);
    var age = o.year - birthDate.year;
    if (_birthdayInYear(o.year).isAfter(o)) {
      age -= 1;
    }
    return age;
  }

  /// This year's (or next year's) birthday, day only.
  DateTime nextBirthdayFrom(DateTime from) {
    final f = dayOnly(from);
    var candidate = _birthdayInYear(f.year);
    if (candidate.isBefore(f)) candidate = _birthdayInYear(f.year + 1);
    return candidate;
  }

  /// Days from [from] until the next birthday (0 = today).
  int daysUntilBirthday(DateTime from) =>
      nextBirthdayFrom(from).difference(dayOnly(from)).inDays;

  DateTime _birthdayInYear(int year) {
    if (birthDate.month == 2 &&
        birthDate.day == 29 &&
        !_isLeapYear(year)) {
      return DateTime(year, 2, 28);
    }
    return DateTime(year, birthDate.month, birthDate.day);
  }

  Person copyWith({String? name, DateTime? birthDate, String? note}) {
    return Person(
      id: id,
      name: name ?? this.name,
      birthDate: birthDate ?? this.birthDate,
      note: note ?? this.note,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'name': name,
      'birthDate': dayOnly(birthDate).toIso8601String(),
      'note': note,
    };
  }

  factory Person.fromJson(Map<String, dynamic> json) {
    return Person(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      birthDate: DateTime.tryParse(json['birthDate'] as String? ?? '') ??
          DateTime(2000),
      note: json['note'] as String? ?? '',
    );
  }
}

class PeopleService {
  const PeopleService();

  Future<List<Person>> loadAll() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(kPeopleStorageKey);
    if (raw == null || raw.isEmpty) return <Person>[];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return <Person>[];
      final people = decoded
          .whereType<Map<String, dynamic>>()
          .map(Person.fromJson)
          .toList();
      people.sort(
        (a, b) => a
            .daysUntilBirthday(DateTime.now())
            .compareTo(b.daysUntilBirthday(DateTime.now())),
      );
      return people;
    } catch (_) {
      return <Person>[];
    }
  }

  Future<void> saveAll(List<Person> people) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      kPeopleStorageKey,
      jsonEncode(people.map((p) => p.toJson()).toList()),
    );
  }

  Future<void> add(Person person) async {
    final people = await loadAll();
    people.add(person);
    await saveAll(people);
  }

  Future<void> update(Person person) async {
    final people = await loadAll();
    final i = people.indexWhere((p) => p.id == person.id);
    if (i >= 0) people[i] = person;
    await saveAll(people);
  }

  Future<void> delete(String id) async {
    final people = await loadAll();
    people.removeWhere((p) => p.id == id);
    await saveAll(people);
  }
}
