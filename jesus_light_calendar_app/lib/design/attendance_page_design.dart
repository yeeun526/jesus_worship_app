import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../function/attendance_page_function.dart';
import '../function/student.dart';
import 'theme_design.dart';
import 'widgets/attendance_table_design.dart';
import 'widgets/student_dialogs_design.dart';

/// 출석부의 모양. 기능은 [AttendancePageFunction]에 있다.
class AttendancePage extends StatefulWidget {
  const AttendancePage({super.key, this.function});

  final AttendancePageFunction? function;

  @override
  State<AttendancePage> createState() => _AttendancePageState();
}

class _AttendancePageState extends State<AttendancePage> {
  late final _function = widget.function ?? AttendancePageFunction();
  late ScaffoldMessengerState _messenger;

  /// 삭제할 학생을 고르는 중인지
  bool _deleting = false;
  Student? _selected;

  @override
  void initState() {
    super.initState();
    // 저장하는 동안 출석부를 나가도 실패하면 알려 준다.
    _function.onSaveFailed = () => _toast('출석을 저장하지 못했습니다. 다시 시도해 주세요.');
    _function.load();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _messenger = ScaffoldMessenger.of(context);
  }

  @override
  void dispose() {
    _function.dispose();
    super.dispose();
  }

  /// 여러 번 눌러도 안내가 쌓이지 않고 마지막 것만 남는다.
  void _toast(String text) => _messenger
    ..clearSnackBars()
    ..showSnackBar(SnackBar(content: Text(text)));

  Future<void> _manage() async {
    final choice = await showDialog<StudentChoice>(
      context: context,
      builder: (_) => StudentMenuDialog(canDelete: _function.hasStudents),
    );
    if (!mounted) return;
    switch (choice) {
      case StudentChoice.add:
        await showAddStudentDialog(context, _function);
      case StudentChoice.delete:
        setState(() => _deleting = true);
      case null:
        break;
    }
  }

  void _stopDeleting() => setState(() {
        _deleting = false;
        _selected = null;
      });

  void _select(Student student) => setState(
        () => _selected = _selected?.uid == student.uid ? null : student,
      );

  Future<void> _delete() async {
    final done = await showDialog<bool>(
      context: context,
      builder: (_) =>
          DeleteStudentDialog(function: _function, student: _selected!),
    );
    if (done == null || !mounted) return;
    if (done) {
      _stopDeleting();
      _toast('학생 명단, 출석 기록, 계정을 삭제했습니다.');
    } else {
      _toast('학생을 삭제하지 못했습니다. 다시 시도해 주세요.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // 삭제할 학생을 고르다가 뒤로 가면 출석부를 나가지 않고 그만둔다.
      canPop: !_deleting,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _stopDeleting();
      },
      child: ListenableBuilder(
        listenable: _function,
        builder: (context, _) => Scaffold(
          appBar: AppBar(
            titleSpacing: 0,
            title: const Text('출석 관리'),
            actions: [_actions()],
          ),
          body: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 12, 8, 10),
                  child: _DepartmentToggle(
                    selected: _function.department,
                    onChanged: (name) {
                      setState(() => _selected = null);
                      _function.showDepartment(name);
                    },
                  ),
                ),
                Expanded(child: _body()),
              ],
            ),
          ),
          // 여기에 두면 아래쪽 안내가 버튼을 가리지 않고 그 위에 뜬다.
          bottomNavigationBar: _deleting ? _deleteButton() : null,
        ),
      ),
    );
  }

  Widget _deleteButton() => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: SizedBox(
            height: 48,
            child: FilledButton.icon(
              onPressed: _selected == null ? null : _delete,
              icon: const Icon(Icons.delete_outline, size: 20),
              label: const Text('선택한 학생 삭제'),
            ),
          ),
        ),
      );

  Widget _body() {
    if (_function.failed) {
      return _message([
        const Text('출석부를 불러오지 못했습니다.'),
        const SizedBox(height: 14),
        OutlinedButton(onPressed: _function.load, child: const Text('다시 시도')),
      ]);
    }
    if (_function.loading) {
      return _message([const CircularProgressIndicator()]);
    }
    return AttendanceTable(
      function: _function,
      deleting: _deleting,
      selected: _selected,
      onSelect: _select,
      onOpen: (student) => showStudentDialog(context, _function, student),
      onBlocked: _toast,
    );
  }

  Widget _message(List<Widget> children) => Center(
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: children),
        ),
      );

  /// 학생 관리, 오늘, 월 이동
  Widget _actions() {
    Widget icon(String tooltip, IconData icon, VoidCallback? onPressed,
            {double width = 44}) =>
        IconButton(
          tooltip: tooltip,
          onPressed: onPressed,
          icon: Icon(icon),
          padding: EdgeInsets.zero,
          constraints: BoxConstraints.tightFor(width: width, height: 48),
          style: IconButton.styleFrom(
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
        );

    // 글씨를 아주 크게 쓰는 휴대폰에서도 버튼이 화면 밖으로 나가지 않게 한다.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.2,
      child: Row(
        children: [
          if (_deleting)
            icon('학생 삭제 그만두기', Icons.close, _stopDeleting)
          else
            icon(
              '학생 관리',
              Icons.group_outlined,
              _function.failed || _function.loading ? null : _manage,
            ),
          OutlinedButton(
            onPressed: () => _function.showMonth(_function.today),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(48, 28),
              padding: const EdgeInsets.symmetric(horizontal: 10),
              visualDensity: VisualDensity.compact,
            ),
            child: const Text('오늘', style: TextStyle(fontSize: 13)),
          ),
          icon('이전 달', Icons.chevron_left, () => _function.moveMonth(-1),
              width: 36),
          Text(
            DateFormat('yyyy.MM').format(_function.month),
            style: const TextStyle(fontSize: 15),
          ),
          icon('다음 달', Icons.chevron_right, () => _function.moveMonth(1),
              width: 36),
          const SizedBox(width: 4),
        ],
      ),
    );
  }
}

/// 전체, 유치부, 유년부, 초등부, 중등부, 고등부 중 하나를 고른다.
class _DepartmentToggle extends StatelessWidget {
  const _DepartmentToggle({required this.selected, required this.onChanged});

  final String? selected;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    final names = [null, for (final department in departments) department.name];
    return Material(
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: AppColors.fieldLine),
      ),
      child: SizedBox(
        height: 40,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final name in names) ...[
              if (name != null)
                const VerticalDivider(width: 1, color: Color(0xFFCCCCCC)),
              Expanded(child: _segment(name)),
            ],
          ],
        ),
      ),
    );
  }

  Widget _segment(String? name) {
    final on = name == selected;
    return Semantics(
      button: true,
      selected: on,
      child: InkWell(
        onTap: () => onChanged(name),
        child: Ink(
          color: on ? AppColors.button : null,
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                name ?? '전체',
                style: TextStyle(
                  fontSize: 13,
                  color: on ? Colors.white : Colors.black,
                  fontWeight: on ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
