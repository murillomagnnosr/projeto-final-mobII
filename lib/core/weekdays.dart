/// Dias de treino do diário: segunda a sexta, numerados como
/// [DateTime.weekday] (1 = segunda … 5 = sexta).
const List<int> trainingWeekdays = [
  DateTime.monday,
  DateTime.tuesday,
  DateTime.wednesday,
  DateTime.thursday,
  DateTime.friday,
];

const Map<int, String> _names = {
  DateTime.monday: 'Segunda',
  DateTime.tuesday: 'Terça',
  DateTime.wednesday: 'Quarta',
  DateTime.thursday: 'Quinta',
  DateTime.friday: 'Sexta',
  DateTime.saturday: 'Sábado',
  DateTime.sunday: 'Domingo',
};

bool isTrainingWeekday(int? weekday) =>
    weekday != null && trainingWeekdays.contains(weekday);

/// `Segunda`, `Terça`…
String weekdayName(int weekday) => _names[weekday] ?? '?';

/// `Seg`, `Ter`…
String weekdayShort(int weekday) => weekdayName(weekday).substring(0, 3);

/// A data mais recente (até [today], inclusive) que cai em [weekday].
DateTime lastOccurrenceOf(int weekday, DateTime today) {
  final day = DateTime(today.year, today.month, today.day);
  final diff = (day.weekday - weekday) % 7;
  return day.subtract(Duration(days: diff));
}
