import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';

/// 1-30 günlük minimalist harcama yoğunluk çizelgesi.
/// Herhangi bir güne dokunarak o güne ait harcamaları filtreler.
class DailyPulseStrip extends StatelessWidget {
  final Map<int, double> dailyMap;
  final int daysInMonth;
  final int currentDay;
  final int? selectedDay;
  final ValueChanged<int?> onSelectDay;

  const DailyPulseStrip({
    super.key,
    required this.dailyMap,
    required this.daysInMonth,
    required this.currentDay,
    required this.selectedDay,
    required this.onSelectDay,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    double maxDaily = 0;
    for (final v in dailyMap.values) {
      if (v > maxDaily) maxDaily = v;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: tokens.border, width: 0.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('GÜNLÜK AKIŞ', style: eyebrowStyle(tokens)),
              const SizedBox(width: 8),
              Flexible(
                child: selectedDay != null
                    ? InkWell(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          onSelectDay(null);
                        },
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          child: Text(
                            '$selectedDay. gün • Temizle',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: tokens.accent,
                            ),
                          ),
                        ),
                      )
                    : Text(
                        'Güne dokunarak filtrele',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 11, color: tokens.textMuted),
                      ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          RepaintBoundary(
            child: SizedBox(
              height: 58,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: daysInMonth,
                separatorBuilder: (_, _) => const SizedBox(width: 4),
                itemBuilder: (context, index) {
                  final day = index + 1;
                  final spent = dailyMap[day] ?? 0.0;
                  final isSelected = selectedDay == day;
                  final isToday = day == currentDay;
                  final barRatio = maxDaily > 0 ? (spent / maxDaily).clamp(0.0, 1.0) : 0.0;
                  final barHeight = spent > 0 ? (8.0 + (barRatio * 24.0)) : 4.0;

                  final barColor = isSelected
                      ? tokens.accent
                      : spent > 0
                          ? tokens.textPrimary.withValues(alpha: 0.72)
                          : tokens.surfaceElevated;

                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      onSelectDay(day);
                    },
                    child: SizedBox(
                      width: 26,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          AnimatedContainer(
                            duration: context.reduceMotion
                                ? Duration.zero
                                : const Duration(milliseconds: 180),
                            curve: Curves.easeOutCubic,
                            width: isSelected ? 10 : 6,
                            height: barHeight,
                            decoration: BoxDecoration(
                              color: barColor,
                              borderRadius: BorderRadius.circular(AppRadius.pill),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '$day',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight:
                                  (isSelected || isToday) ? FontWeight.w700 : FontWeight.w500,
                              color: isSelected
                                  ? tokens.accent
                                  : isToday
                                      ? tokens.textPrimary
                                      : tokens.textMuted,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
