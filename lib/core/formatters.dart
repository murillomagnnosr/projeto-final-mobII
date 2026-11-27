import 'package:intl/intl.dart';

import '../data/models/progress_metric.dart';

final NumberFormat _number = NumberFormat('#,##0.#', 'pt_BR');
final DateFormat _date = DateFormat('dd/MM/yyyy');
final DateFormat _shortDate = DateFormat('dd/MM');

/// `1234.5` → `1.234,5`
String formatNumber(double value) => _number.format(value);

/// `82.5` → `82,5 kg`
String formatKg(double value) => '${formatNumber(value)} kg';

String formatMetric(double value, ProgressMetric metric) =>
    '${formatNumber(value)} ${metric.unit}';

String formatDate(DateTime date) => _date.format(date);

String formatShortDate(DateTime date) => _shortDate.format(date);

/// Aceita vírgula ou ponto como separador decimal.
double? parseDecimal(String input) =>
    double.tryParse(input.trim().replaceAll(',', '.'));
