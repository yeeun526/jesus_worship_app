import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';

import '../../function/holidays.dart';
import '../theme_design.dart';

final firstDay = DateTime(2000);
final lastDay = DateTime(2100, 12, 31);

/// 한 달 달력. 주어진 자리를 꽉 채운다.
/// 일요일과 공휴일은 빨간색, 토요일은 파란색이다.
class MonthCalendar extends StatelessWidget {
  const MonthCalendar({
    super.key,
    required this.month,
    required this.selected,
    required this.onSelected,
    required this.onMonthChanged,
    this.hasEvent,
  });

  /// 보고 있는 달
  final DateTime month;
  final DateTime selected;
  final ValueChanged<DateTime> onSelected;
  final ValueChanged<DateTime> onMonthChanged;

  /// 그날 일정이 있으면 점을 찍는다.
  final bool Function(DateTime day)? hasEvent;

  static Color _color(DateTime day, {Color weekday = Colors.black}) {
    if (day.weekday == DateTime.sunday || holidayName(day) != null) {
      return AppColors.sunday;
    }
    return day.weekday == DateTime.saturday ? AppColors.saturday : weekday;
  }

  @override
  Widget build(BuildContext context) {
    return TableCalendar<void>(
      locale: 'ko_KR',
      firstDay: firstDay,
      lastDay: lastDay,
      focusedDay: month,
      headerVisible: false,
      shouldFillViewport: true,
      daysOfWeekHeight: 20,
      availableGestures: AvailableGestures.horizontalSwipe,
      onDaySelected: (day, _) =>
          onSelected(DateTime(day.year, day.month, day.day)),
      onPageChanged: onMonthChanged,
      calendarBuilders: CalendarBuilders(
        dowBuilder: (context, day) {
          final color = switch (day.weekday) {
            DateTime.sunday => AppColors.sunday,
            DateTime.saturday => AppColors.saturday,
            _ => AppColors.label,
          };
          return Center(
            child: Text(
              '월화수목금토일'[day.weekday - 1],
              textScaler: TextScaler.noScaling,
              style: TextStyle(fontSize: 12, color: color),
            ),
          );
        },
        prioritizedBuilder: (context, day, shownMonth) =>
            _day(day, inMonth: day.month == shownMonth.month),
      ),
    );
  }

  Widget _day(DateTime day, {required bool inMonth}) {
    final isSelected = inMonth && isSameDay(day, selected);
    final isToday = inMonth && isSameDay(day, DateTime.now());

    return LayoutBuilder(
      builder: (context, box) {
        // 가로 모드나 작은 휴대폰에서는 칸 높이에 맞춰 줄어든다.
        final size = math.max(0.0, math.min(31.0, box.maxHeight - 8));
        return Column(
          children: [
            Container(
              width: size,
              height: size,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isSelected ? AppColors.button : null,
                border: isToday && !isSelected
                    ? Border.all(color: const Color(0xFF555555), width: 1.5)
                    : null,
              ),
              child: Text(
                '${day.day}',
                textScaler: TextScaler.noScaling,
                style: TextStyle(
                  fontSize: math.min(14, size * .6),
                  height: 1.1,
                  color: isSelected
                      ? Colors.white
                      : inMonth
                          ? _color(day)
                          : const Color(0xFFBBBBBB),
                ),
              ),
            ),
            if (inMonth && (hasEvent?.call(day) ?? false) && size > 0)
              Container(
                key: ValueKey('dot-${day.month}-${day.day}'),
                width: 6,
                height: 6,
                margin: const EdgeInsets.only(top: 1),
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.eventDot,
                ),
              ),
          ],
        );
      },
    );
  }
}
