import 'package:flutter/material.dart';

import 'app_dialog_design.dart';
import 'month_calendar_design.dart';
import 'wheel_design.dart';

/// 년/월 선택 창. 취소하면 null, 확인하면 그 달의 1일을 돌려준다.
Future<DateTime?> showMonthDialog(BuildContext context, DateTime month) =>
    showDialog(context: context, builder: (_) => _MonthDialog(month));

/// 날짜 선택 창. 취소하면 null이다.
Future<DateTime?> showDateDialog(BuildContext context, DateTime date) =>
    showDialog(context: context, builder: (_) => _DateDialog(date));

/// "2027년 1월"을 누르면 년/월 선택 창이 뜬다.
class MonthButton extends StatelessWidget {
  const MonthButton({super.key, required this.month, required this.onChanged});

  final DateTime month;
  final ValueChanged<DateTime> onChanged;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: () async {
        final picked = await showMonthDialog(context, month);
        if (picked != null) onChanged(picked);
      },
      style: TextButton.styleFrom(
        foregroundColor: Colors.black,
        padding: const EdgeInsets.symmetric(horizontal: 6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '${month.year}년 ${month.month}월',
            style: const TextStyle(fontSize: 16),
          ),
          const Icon(Icons.arrow_drop_down, size: 20),
        ],
      ),
    );
  }
}

/// 이전 달과 다음 달 화살표
class MonthArrow extends StatelessWidget {
  const MonthArrow({
    super.key,
    required this.month,
    required this.by,
    required this.onChanged,
  });

  final DateTime month;

  /// 이전 달은 -1, 다음 달은 1
  final int by;
  final ValueChanged<DateTime> onChanged;

  @override
  Widget build(BuildContext context) {
    final target = DateTime(month.year, month.month + by);
    final inRange = !target.isBefore(firstDay) && !target.isAfter(lastDay);
    return IconButton(
      tooltip: by < 0 ? '이전 달' : '다음 달',
      onPressed: inRange ? () => onChanged(target) : null,
      icon: Icon(by < 0 ? Icons.chevron_left : Icons.chevron_right),
    );
  }
}

class _MonthDialog extends StatefulWidget {
  const _MonthDialog(this.month);

  final DateTime month;

  @override
  State<_MonthDialog> createState() => _MonthDialogState();
}

class _MonthDialogState extends State<_MonthDialog> {
  late int _year = widget.month.year;
  late int _month = widget.month.month;
  late final _yearWheel =
      FixedExtentScrollController(initialItem: _year - firstDay.year);
  late final _monthWheel = FixedExtentScrollController(initialItem: _month - 1);

  @override
  void dispose() {
    _yearWheel.dispose();
    _monthWheel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppDialog(
      title: '년/월 선택',
      actions: [
        DialogAction('취소', onPressed: () => Navigator.pop(context)),
        DialogAction(
          '확인',
          strong: true,
          onPressed: () => Navigator.pop(context, DateTime(_year, _month)),
        ),
      ],
      child: WheelRow(
        children: [
          Wheel(
            label: '년',
            controller: _yearWheel,
            items: [
              for (var y = firstDay.year; y <= lastDay.year; y++) '$y년',
            ],
            onChanged: (item) => _year = firstDay.year + item,
          ),
          Wheel(
            label: '월',
            controller: _monthWheel,
            items: [for (var m = 1; m <= 12; m++) '$m월'],
            loop: true,
            onChanged: (item) => _month = item % 12 + 1,
          ),
        ],
      ),
    );
  }
}

class _DateDialog extends StatefulWidget {
  const _DateDialog(this.date);

  final DateTime date;

  @override
  State<_DateDialog> createState() => _DateDialogState();
}

class _DateDialogState extends State<_DateDialog> {
  late DateTime _date = widget.date;
  late DateTime _month = widget.date;

  void _setMonth(DateTime month) => setState(() => _month = month);

  @override
  Widget build(BuildContext context) {
    return AppDialog(
      title: '날짜 선택',
      actions: [
        DialogAction('취소', onPressed: () => Navigator.pop(context)),
        DialogAction(
          '확인',
          strong: true,
          onPressed: () => Navigator.pop(context, _date),
        ),
      ],
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: MonthButton(month: _month, onChanged: _setMonth),
                ),
              ),
              MonthArrow(month: _month, by: -1, onChanged: _setMonth),
              MonthArrow(month: _month, by: 1, onChanged: _setMonth),
            ],
          ),
          SizedBox(
            height: 260,
            child: MonthCalendar(
              month: _month,
              selected: _date,
              onMonthChanged: _setMonth,
              onSelected: (day) => setState(() => _date = _month = day),
            ),
          ),
        ],
      ),
    );
  }
}
