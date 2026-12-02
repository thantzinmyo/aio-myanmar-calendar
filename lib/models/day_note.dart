// Per-day notes, stored locally only. Pure Dart: no Flutter imports.

/// One note attached to a calendar day.
class DayNote {
  String id;
  DateTime date; // day only (time ignored)
  String text;
  DateTime updatedAt;

  DayNote({
    required this.id,
    required this.date,
    required this.text,
    DateTime? updatedAt,
  }) : updatedAt = updatedAt ?? DateTime.now();

  static DateTime dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'date': dayOnly(date).toIso8601String(),
      'text': text,
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory DayNote.fromJson(Map<String, dynamic> json) {
    return DayNote(
      id: json['id'] as String? ?? '',
      date: DateTime.tryParse('${json['date']}') ?? DateTime.now(),
      text: json['text'] as String? ?? '',
      updatedAt: DateTime.tryParse('${json['updatedAt']}') ?? DateTime.now(),
    );
  }

  DayNote copyWith({String? id, DateTime? date, String? text, DateTime? updatedAt}) {
    return DayNote(
      id: id ?? this.id,
      date: date ?? this.date,
      text: text ?? this.text,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
