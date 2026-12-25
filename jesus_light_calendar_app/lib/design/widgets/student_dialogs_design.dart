import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../function/attendance_page_function.dart';
import '../../function/student.dart';
import '../../function/student_service.dart';
import '../theme_design.dart';
import 'app_dialog_design.dart';

enum StudentChoice { add, delete }

/// 학생을 추가할지 삭제할지 고르는 창
class StudentMenuDialog extends StatelessWidget {
  const StudentMenuDialog({super.key, required this.canDelete});

  /// 학생이 한 명도 없으면 삭제를 누를 수 없다.
  final bool canDelete;

  @override
  Widget build(BuildContext context) {
    Widget item(StudentChoice choice, IconData icon, String label,
            {bool enabled = true}) =>
        ListTile(
          contentPadding: EdgeInsets.zero,
          enabled: enabled,
          leading: Icon(icon),
          title: Text(label, style: const TextStyle(fontSize: 16)),
          onTap: () => Navigator.pop(context, choice),
        );

    return AppDialog(
      title: '학생 관리',
      actions: [
        DialogAction('취소', onPressed: () => Navigator.pop(context)),
      ],
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          children: [
            item(StudentChoice.add, Icons.person_add_alt_outlined, '학생 추가'),
            const Divider(height: 1, color: AppColors.divider),
            item(StudentChoice.delete, Icons.person_remove_outlined, '학생 삭제',
                enabled: canDelete),
          ],
        ),
      ),
    );
  }
}

/// 학생 추가 창을 열고, 계정을 만들면 임시 비밀번호를 보여준다.
Future<void> showAddStudentDialog(
  BuildContext context,
  AttendancePageFunction function,
) async {
  final created = await showDialog<({String email, String password})>(
    context: context,
    builder: (_) => _AddStudentDialog(function: function),
  );
  if (created == null || !context.mounted) return;
  await _showPassword(
    context,
    title: '학생 계정이 생성됐습니다',
    email: created.email,
    password: created.password,
  );
}

/// 학생 정보 창을 연다. 여기서 태어난 연도를 바꾸거나 임시 비밀번호를 재발급한다.
Future<void> showStudentDialog(
  BuildContext context,
  AttendancePageFunction function,
  Student student,
) async {
  final password = await showDialog<String>(
    context: context,
    builder: (_) => _StudentDialog(function: function, student: student),
  );
  if (password == null || !context.mounted) return;
  await _showPassword(
    context,
    title: '임시 비밀번호를 재발급했습니다',
    email: student.email,
    password: password,
  );
}

Future<void> _showPassword(
  BuildContext context, {
  required String title,
  required String email,
  required String password,
}) =>
    showDialog<void>(
      context: context,
      builder: (_) =>
          _PasswordDialog(title: title, email: email, password: password),
    );

class _AddStudentDialog extends StatefulWidget {
  const _AddStudentDialog({required this.function});

  final AttendancePageFunction function;

  @override
  State<_AddStudentDialog> createState() => _AddStudentDialogState();
}

class _AddStudentDialogState extends State<_AddStudentDialog> {
  final _messenger = GlobalKey<ScaffoldMessengerState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _birthYear = TextEditingController();
  String? _nameError;
  String? _emailError;
  String? _birthYearError;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _birthYear.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final function = widget.function;
    setState(() {
      _nameError = function.nameError(_name.text);
      _emailError = function.emailError(_email.text);
      _birthYearError = function.birthYearError(_birthYear.text);
    });
    if ((_nameError ?? _emailError ?? _birthYearError) != null) return;

    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    String? password;
    var emailInUse = false;
    try {
      password = await function.addStudent(
        name: _name.text,
        email: _email.text,
        birthYear: _birthYear.text,
      );
    } on EmailInUseException {
      emailInUse = true;
    }
    if (!mounted) return;
    if (password != null) {
      Navigator.pop(context, (
        email: _email.text.trim().toLowerCase(),
        password: password,
      ));
      return;
    }
    setState(() {
      _saving = false;
      if (emailInUse) _emailError = '이미 등록된 이메일입니다.';
    });
    if (!emailInUse) {
      _messenger.currentState?.showSnackBar(
        const SnackBar(content: Text('계정을 만들지 못했습니다. 다시 시도해 주세요.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppDialog(
      title: '학생 추가',
      locked: _saving,
      messengerKey: _messenger,
      actions: [
        DialogAction(
          '취소',
          onPressed: _saving ? null : () => Navigator.pop(context),
        ),
        DialogAction('계정 만들기',
            strong: true, loading: _saving, onPressed: _save),
      ],
      child: Column(
        children: [
          TextField(
            controller: _name,
            enabled: !_saving,
            textInputAction: TextInputAction.next,
            inputFormatters: [LengthLimitingTextInputFormatter(80)],
            decoration: InputDecoration(
              labelText: '학생 이름',
              errorText: _nameError,
            ),
            onChanged: (_) => setState(() => _nameError = null),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _email,
            enabled: !_saving,
            autocorrect: false,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: '학생 로그인 이메일',
              errorText: _emailError,
            ),
            onChanged: (_) => setState(() => _emailError = null),
          ),
          const SizedBox(height: 10),
          _BirthYearField(
            function: widget.function,
            controller: _birthYear,
            enabled: !_saving,
            error: _birthYearError,
            onChanged: () => setState(() => _birthYearError = null),
          ),
        ],
      ),
    );
  }
}

/// 태어난 연도 칸. 아래에 나이와 부서를 바로 보여준다.
class _BirthYearField extends StatelessWidget {
  const _BirthYearField({
    required this.function,
    required this.controller,
    required this.enabled,
    required this.error,
    required this.onChanged,
  });

  final AttendancePageFunction function;
  final TextEditingController controller;
  final bool enabled;
  final String? error;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      enabled: enabled,
      keyboardType: TextInputType.number,
      textInputAction: TextInputAction.done,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(4),
      ],
      decoration: InputDecoration(
        labelText: '태어난 연도 (4자리)',
        // 비어 있을 때도 자리를 두어 창의 높이가 바뀌지 않게 한다.
        helperText: function.birthYearHint(controller.text) ?? ' ',
        helperStyle: const TextStyle(fontSize: 13, color: AppColors.label),
        errorText: error,
      ),
      onChanged: (_) => onChanged(),
    );
  }
}

/// 임시 비밀번호는 다시 볼 수 없어서, "확인"을 눌러야만 닫힌다.
class _PasswordDialog extends StatefulWidget {
  const _PasswordDialog({
    required this.title,
    required this.email,
    required this.password,
  });

  final String title;
  final String email;
  final String password;

  @override
  State<_PasswordDialog> createState() => _PasswordDialogState();
}

class _PasswordDialogState extends State<_PasswordDialog> {
  final _messenger = GlobalKey<ScaffoldMessengerState>();

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.password));
    _messenger.currentState
      ?..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('임시 비밀번호를 복사했습니다.')));
  }

  @override
  Widget build(BuildContext context) {
    return AppDialog(
      title: widget.title,
      locked: true,
      messengerKey: _messenger,
      actions: [
        DialogAction('확인',
            strong: true, onPressed: () => Navigator.pop(context)),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('이메일: ${widget.email}'),
          const SizedBox(height: 6),
          Row(
            children: [
              const Expanded(child: Text('임시 비밀번호')),
              OutlinedButton(
                onPressed: _copy,
                style: OutlinedButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                ),
                child: const Text('복사하기'),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.tableHead,
              borderRadius: BorderRadius.circular(6),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child:
                  Text(widget.password, style: const TextStyle(fontSize: 15)),
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            '임시 비밀번호는 이 화면에서만 확인할 수 있으니 안전한 방법으로 전달해 주세요.',
          ),
        ],
      ),
    );
  }
}

/// 재발급하면 새 임시 비밀번호를 돌려주며 닫힌다.
class _StudentDialog extends StatefulWidget {
  const _StudentDialog({required this.function, required this.student});

  final AttendancePageFunction function;
  final Student student;

  @override
  State<_StudentDialog> createState() => _StudentDialogState();
}

class _StudentDialogState extends State<_StudentDialog> {
  final _messenger = GlobalKey<ScaffoldMessengerState>();
  bool _working = false;

  Future<void> _reissue() async {
    setState(() => _working = true);
    final password = await widget.function.reissuePassword(widget.student);
    if (!mounted) return;
    if (password != null) return Navigator.pop(context, password);
    setState(() => _working = false);
    _messenger.currentState?.showSnackBar(
      const SnackBar(content: Text('재발급하지 못했습니다. 다시 시도해 주세요.')),
    );
  }

  Future<void> _changeBirthYear(Student student) async {
    await showDialog<void>(
      context: context,
      builder: (_) =>
          _BirthYearDialog(function: widget.function, student: student),
    );
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final student = widget.function.latest(widget.student);
    final department = widget.function.departmentName(student);
    final birthYear = student.birthYear == null
        ? '태어난 연도 없음'
        : '${student.birthYear}년생${department == null ? '' : ', $department'}';

    return AppDialog(
      title: student.name,
      locked: _working,
      messengerKey: _messenger,
      actions: [
        DialogAction(
          '닫기',
          onPressed: _working ? null : () => Navigator.pop(context),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('이메일: ${student.email}'),
          DialogLine(
            text: birthYear,
            action: '변경',
            onPressed: _working ? null : () => _changeBirthYear(student),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 44,
            child: OutlinedButton(
              onPressed: _working ? null : _reissue,
              child: _working
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('임시 비밀번호 재발급'),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            '재발급하면 지금 비밀번호로는 로그인할 수 없습니다.',
            style: TextStyle(fontSize: 13, color: AppColors.label),
          ),
        ],
      ),
    );
  }
}

class _BirthYearDialog extends StatefulWidget {
  const _BirthYearDialog({required this.function, required this.student});

  final AttendancePageFunction function;
  final Student student;

  @override
  State<_BirthYearDialog> createState() => _BirthYearDialogState();
}

class _BirthYearDialogState extends State<_BirthYearDialog> {
  final _messenger = GlobalKey<ScaffoldMessengerState>();
  late final _birthYear =
      TextEditingController(text: widget.student.birthYear?.toString());
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _birthYear.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _error = widget.function.birthYearError(_birthYear.text));
    if (_error != null) return;
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    final saved =
        await widget.function.changeBirthYear(widget.student, _birthYear.text);
    if (!mounted) return;
    if (saved) return Navigator.pop(context);
    setState(() => _saving = false);
    _messenger.currentState?.showSnackBar(
      const SnackBar(content: Text('태어난 연도를 저장하지 못했습니다. 다시 시도해 주세요.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppDialog(
      title: '태어난 연도 변경',
      locked: _saving,
      messengerKey: _messenger,
      actions: [
        DialogAction(
          '취소',
          onPressed: _saving ? null : () => Navigator.pop(context),
        ),
        DialogAction('저장', strong: true, loading: _saving, onPressed: _save),
      ],
      child: _BirthYearField(
        function: widget.function,
        controller: _birthYear,
        enabled: !_saving,
        error: _error,
        onChanged: () => setState(() => _error = null),
      ),
    );
  }
}

/// 학생 삭제 확인 창. 취소하면 null, 지웠으면 true, 실패하면 false를 돌려준다.
class DeleteStudentDialog extends StatefulWidget {
  const DeleteStudentDialog({
    super.key,
    required this.function,
    required this.student,
  });

  final AttendancePageFunction function;
  final Student student;

  @override
  State<DeleteStudentDialog> createState() => _DeleteStudentDialogState();
}

class _DeleteStudentDialogState extends State<DeleteStudentDialog> {
  bool _deleting = false;

  Future<void> _delete() async {
    setState(() => _deleting = true);
    final done = await widget.function.deleteStudent(widget.student);
    if (mounted) Navigator.pop(context, done);
  }

  @override
  Widget build(BuildContext context) {
    return AppDialog(
      title: '학생 삭제',
      locked: _deleting,
      actions: [
        DialogAction(
          '취소',
          onPressed: _deleting ? null : () => Navigator.pop(context),
        ),
        DialogAction('삭제',
            strong: true, loading: _deleting, onPressed: _delete),
      ],
      child: Text(
        '${widget.student.name} 학생의 명단, 모든 출석 기록, 로그인 계정을 함께 삭제할까요? '
        '삭제하면 되돌릴 수 없습니다.',
      ),
    );
  }
}
