// Merit diary entry: one day's good deeds, stored locally only.
// Pure Dart: no Flutter imports, no I/O.

/// One merit-diary entry for a calendar day.
class MeritEntry {
  String id;
  DateTime date; // day only (time ignored)
  double donationAmount; // kyat; 0 when no donation
  String note;
  bool fivePrecepts; // ၅ ပါး သီလ
  bool eightPrecepts; // ၈ ပါး သီလ
  int meditationMinutes;

  MeritEntry({
    required this.id,
    required this.date,
    this.donationAmount = 0,
    this.note = '',
    this.fivePrecepts = false,
    this.eightPrecepts = false,
    this.meditationMinutes = 0,
  });

  static DateTime dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'date': dayOnly(date).toIso8601String(),
      'donationAmount': donationAmount,
      'note': note,
      'fivePrecepts': fivePrecepts,
      'eightPrecepts': eightPrecepts,
      'meditationMinutes': meditationMinutes,
    };
  }

  factory MeritEntry.fromJson(Map<String, dynamic> json) {
    return MeritEntry(
      id: json['id'] as String? ?? '',
      date: DateTime.tryParse('${json['date']}') ?? DateTime.now(),
      donationAmount: json['donationAmount'] is num
          ? (json['donationAmount'] as num).toDouble()
          : double.tryParse('${json['donationAmount']}') ?? 0,
      note: json['note'] as String? ?? '',
      fivePrecepts: json['fivePrecepts'] == true,
      eightPrecepts: json['eightPrecepts'] == true,
      meditationMinutes: json['meditationMinutes'] is int
          ? json['meditationMinutes'] as int
          : int.tryParse('${json['meditationMinutes']}') ?? 0,
    );
  }

  MeritEntry copyWith({
    String? id,
    DateTime? date,
    double? donationAmount,
    String? note,
    bool? fivePrecepts,
    bool? eightPrecepts,
    int? meditationMinutes,
  }) {
    return MeritEntry(
      id: id ?? this.id,
      date: date ?? this.date,
      donationAmount: donationAmount ?? this.donationAmount,
      note: note ?? this.note,
      fivePrecepts: fivePrecepts ?? this.fivePrecepts,
      eightPrecepts: eightPrecepts ?? this.eightPrecepts,
      meditationMinutes: meditationMinutes ?? this.meditationMinutes,
    );
  }
}

/// Monthly totals for the merit diary summary header.
class MeritMonthSummary {
  final int entries;
  final double totalDonation;
  final int totalMeditationMinutes;
  final int preceptDays; // days with 5 or 8 precepts kept

  const MeritMonthSummary({
    required this.entries,
    required this.totalDonation,
    required this.totalMeditationMinutes,
    required this.preceptDays,
  });
}
