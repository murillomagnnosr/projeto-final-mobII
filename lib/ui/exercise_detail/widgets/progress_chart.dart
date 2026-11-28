import 'dart:math' as math;

import 'package:design_system_ponto/design_system.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../core/formatters.dart';
import '../../../data/models/progress_metric.dart';

/// Gráfico de linha com a evolução de uma métrica ao longo dos treinos.
class ProgressChart extends StatelessWidget {
  const ProgressChart({super.key, required this.points, required this.metric});

  final List<ProgressPoint> points;
  final ProgressMetric metric;

  @override
  Widget build(BuildContext context) {
    final c = context.ds;

    if (points.isEmpty) {
      return Center(
        child: Text(
          'Registre treinos para ver o gráfico de evolução.',
          style: DsTypography.bodySmall.copyWith(color: c.textSecondary),
          textAlign: TextAlign.center,
        ),
      );
    }

    final values = points.map((p) => p.value);
    final minValue = values.reduce(math.min);
    final maxValue = values.reduce(math.max);
    var padding = (maxValue - minValue) * 0.2;
    if (padding == 0) padding = math.max(1, maxValue * 0.1);
    final labelEvery = math.max(1, (points.length / 5).ceil());
    final single = points.length == 1;
    final axisStyle = DsTypography.caption.copyWith(color: c.textSecondary);

    return LineChart(
      duration: const Duration(milliseconds: 300),
      LineChartData(
        minX: single ? -1 : 0,
        maxX: single ? 1 : (points.length - 1).toDouble(),
        minY: math.max(0, minValue - padding),
        maxY: maxValue + padding,
        borderData: FlBorderData(show: false),
        gridData: FlGridData(
          drawVerticalLine: false,
          getDrawingHorizontalLine: (_) =>
              FlLine(color: c.border, strokeWidth: 1),
        ),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(),
          rightTitles: const AxisTitles(),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 44,
              getTitlesWidget: (value, meta) {
                if (value == meta.min || value == meta.max) {
                  return const SizedBox.shrink();
                }
                return SideTitleWidget(
                  meta: meta,
                  child: Text(formatNumber(value), style: axisStyle),
                );
              },
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: 1,
              reservedSize: 28,
              getTitlesWidget: (value, meta) {
                final index = value.round();
                final isLabeled =
                    value == index &&
                    index >= 0 &&
                    index < points.length &&
                    // Conta a partir do último ponto: a data mais recente
                    // sempre aparece e os rótulos nunca se sobrepõem.
                    (points.length - 1 - index) % labelEvery == 0;
                if (!isLabeled) return const SizedBox.shrink();
                return SideTitleWidget(
                  meta: meta,
                  child: Text(
                    formatShortDate(points[index].date),
                    style: axisStyle,
                  ),
                );
              },
            ),
          ),
        ),
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            getTooltipColor: (_) => c.textPrimary,
            fitInsideHorizontally: true,
            fitInsideVertically: true,
            getTooltipItems: (spots) => [
              for (final spot in spots)
                LineTooltipItem(
                  '${formatDate(points[spot.x.toInt()].date)}\n'
                  '${formatMetric(spot.y, metric)}',
                  TextStyle(color: c.surface, fontWeight: FontWeight.w600),
                ),
            ],
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: [
              for (var i = 0; i < points.length; i++)
                FlSpot(i.toDouble(), points[i].value),
            ],
            isCurved: true,
            preventCurveOverShooting: true,
            color: c.accent,
            barWidth: 3,
            dotData: FlDotData(
              getDotPainter: (spot, percent, bar, index) => FlDotCirclePainter(
                radius: 4,
                color: c.accent,
                strokeWidth: 2,
                strokeColor: c.surface,
              ),
            ),
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  c.accent.withValues(alpha: 0.30),
                  c.accent.withValues(alpha: 0.0),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
