import 'package:intl/intl.dart';

enum PeriodPreset {
  today,
  days7,
  days30,
  thisMonth,
  thisYear,
  custom,
}

class PeriodFilter {
  const PeriodFilter({
    required this.preset,
    this.startDate,
    this.endDate,
  });

  final PeriodPreset preset;
  final DateTime? startDate;
  final DateTime? endDate;

  static final _iso = DateFormat('yyyy-MM-dd');
  static final _short = DateFormat('dd MMM', 'id_ID');

  String get label => switch (preset) {
        PeriodPreset.today => 'Hari Ini',
        PeriodPreset.days7 => '7 Hari',
        PeriodPreset.days30 => '30 Hari',
        PeriodPreset.thisMonth => 'Bulan Ini',
        PeriodPreset.thisYear => 'Tahun Ini',
        PeriodPreset.custom => (startDate != null && endDate != null)
            ? (startDate == endDate
                ? _short.format(startDate!)
                : '${_short.format(startDate!)} – ${_short.format(endDate!)}')
            : 'Kustom',
      };

  /// Mapping parameter query yang cocok dengan `ReportController::applyDateFilter`.
  Map<String, dynamic> toQueryParams({bool refresh = false}) {
    final map = switch (preset) {
      PeriodPreset.today => <String, dynamic>{'period': 'today'},
      PeriodPreset.days7 => <String, dynamic>{'days': 7},
      PeriodPreset.days30 => <String, dynamic>{'days': 30},
      PeriodPreset.thisMonth => <String, dynamic>{'period': 'this_month'},
      PeriodPreset.thisYear => <String, dynamic>{'period': 'this_year'},
      PeriodPreset.custom => <String, dynamic>{
          if (startDate != null) 'start_date': _iso.format(startDate!),
          if (endDate != null) 'end_date': _iso.format(endDate!),
        },
    };
    if (refresh) {
      map['refresh'] = '1';
    }
    return map;
  }

  @override
  bool operator ==(Object other) {
    return other is PeriodFilter &&
        other.preset == preset &&
        other.startDate == startDate &&
        other.endDate == endDate;
  }

  @override
  int get hashCode => Object.hash(preset, startDate, endDate);
}
