class WeatherDay {
  const WeatherDay({
    required this.date,
    required this.tempMinC,
    required this.tempMaxC,
  });

  final DateTime date;
  final double tempMinC;
  final double tempMaxC;

  factory WeatherDay.fromMap(Map<String, dynamic> map) {
    return WeatherDay(
      date: DateTime.parse(map['date'] as String),
      tempMinC: (map['tempMinC'] as num).toDouble(),
      tempMaxC: (map['tempMaxC'] as num).toDouble(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'date': date.toIso8601String(),
      'tempMinC': tempMinC,
      'tempMaxC': tempMaxC,
    };
  }
}

class WeatherReport {
  const WeatherReport({
    required this.locationLabel,
    required this.currentTempC,
    required this.days,
  });

  final String locationLabel;
  final double currentTempC;
  final List<WeatherDay> days;

  factory WeatherReport.fromMap(Map<String, dynamic> map) {
    final daysRaw = (map['days'] as List?) ?? const [];
    return WeatherReport(
      locationLabel: (map['locationLabel'] as String?)?.trim() ?? '',
      currentTempC: (map['currentTempC'] as num?)?.toDouble() ?? 0,
      days: daysRaw
          .whereType<Map<String, dynamic>>()
          .map(WeatherDay.fromMap)
          .toList(growable: false),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'locationLabel': locationLabel,
      'currentTempC': currentTempC,
      'days': days.map((d) => d.toMap()).toList(growable: false),
    };
  }
}
