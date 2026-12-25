import 'package:flutter/material.dart';

import '../../function/attendance_page_function.dart';
import '../../function/attendance_service.dart';
import '../../function/student.dart';
import '../theme_design.dart';

/// 이름과 그달의 일요일로 된 출석표. 날짜 줄은 고정되고 이름만 위아래로 스크롤한다.
class AttendanceTable extends StatelessWidget {
  const AttendanceTable({
    super.key,
    required this.function,
    required this.deleting,
    required this.selected,
    required this.onSelect,
    required this.onOpen,
    required this.onBlocked,
  });

  final AttendancePageFunction function;

  /// 삭제할 학생을 고르는 중인지. 이때는 출석이 바뀌지 않는다.
  final bool deleting;
  final Student? selected;
  final ValueChanged<Student> onSelect;
  final ValueChanged<Student> onOpen;

  /// 체크할 수 없는 "-" 칸을 누르면 이유를 넘긴다.
  final ValueChanged<String> onBlocked;

  static const _nameWidth = 96.0;

  @override
  Widget build(BuildContext context) {
    final sundays = function.sundays;
    final students = function.students;
    return Column(
      children: [
        _head(sundays),
        Expanded(
          child: students.isEmpty
              ? Center(
                  child: Text(
                    function.department == null
                        ? '등록된 학생이 없습니다.'
                        : '이 부서에 학생이 없습니다.',
                    style: const TextStyle(color: AppColors.label),
                  ),
                )
              : ListView.builder(
                  itemCount: students.length,
                  itemBuilder: (_, index) => _row(students[index], sundays),
                ),
        ),
      ],
    );
  }

  Widget _head(List<DateTime> sundays) {
    return Container(
      color: AppColors.tableHead,
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          const SizedBox(
            width: _nameWidth,
            child: Padding(
              padding: EdgeInsets.only(left: 12),
              child: Text(
                '이름',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
              ),
            ),
          ),
          for (final day in sundays)
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  children: [
                    Text(
                      '${day.month}/${day.day}',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      function.countLabel(day),
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.label,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _row(Student student, List<DateTime> sundays) {
    final checked = selected?.uid == student.uid;
    final row = Container(
      height: 48,
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFFE5E5E5))),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: _nameWidth,
            child: InkWell(
              onTap: deleting ? null : () => onOpen(student),
              child: Row(
                children: [
                  SizedBox(width: deleting ? 8 : 12),
                  if (deleting) ...[
                    Icon(
                      checked ? Icons.check_box : Icons.check_box_outline_blank,
                      size: 22,
                      color: AppColors.button,
                    ),
                    const SizedBox(width: 4),
                  ],
                  Expanded(
                    child: Text(
                      student.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 14),
                    ),
                  ),
                ],
              ),
            ),
          ),
          for (final day in sundays) Expanded(child: _cell(student, day)),
        ],
      ),
    );
    if (!deleting) return row;
    return Semantics(
      checked: checked,
      child: InkWell(onTap: () => onSelect(student), child: row),
    );
  }

  Widget _cell(Student student, DateTime day) {
    final reason = function.whyNotMark(student, day);
    final canMark = reason == null;
    final onTap = deleting
        ? null
        : () => canMark ? function.toggle(student, day) : onBlocked(reason);
    final mark = canMark ? function.markOf(student, day) : null;
    final (symbol, color, label) = switch (mark) {
      _ when !canMark => ('-', AppColors.notTarget, '대상 아님'),
      Mark.present => ('○', const Color(0xFF222222), '출석'),
      Mark.absent => ('×', AppColors.absent, '결석'),
      null => ('', Colors.black, '미체크'),
    };
    return Semantics(
      label: '${student.name} ${day.month}월 ${day.day}일 $label',
      button: canMark && !deleting,
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        key: ValueKey('${student.uid} ${day.day}'),
        onTap: onTap,
        child: Center(
          child: Text(
            symbol,
            textScaler: TextScaler.noScaling,
            style: TextStyle(fontSize: 20, color: color),
          ),
        ),
      ),
    );
  }
}
