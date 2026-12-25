import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../function/calendar_page_function.dart';
import '../../function/event.dart';
import '../../function/time_pick_function.dart';
import 'app_dialog_design.dart';
import 'date_dialogs_design.dart';
import 'time_picker_design.dart';

/// 일정 추가 창과 일정 수정 창
class EventDialog extends StatefulWidget {
  const EventDialog({
    super.key,
    required this.function,
    required this.date,
    this.event,
    this.uid,
  });

  final CalendarPageFunction function;

  /// 처음에 보여줄 날짜와 시간
  final DateTime date;

  /// 고칠 일정. 새로 추가할 때는 null이다.
  final Event? event;

  /// 일정을 추가하는 교사
  final String? uid;

  @override
  State<EventDialog> createState() => _EventDialogState();
}

class _EventDialogState extends State<EventDialog> {
  late final _title = TextEditingController(text: widget.event?.title);
  late final _time = TimePickFunction(widget.date);
  final _timePicker = GlobalKey<TimePickerState>();
  late DateTime _day = widget.date;
  String? _titleError;
  bool _pickingTime = false;
  bool _saving = false;

  DateTime get _date =>
      DateTime(_day.year, _day.month, _day.day, _time.hour24, _time.minute);

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    FocusScope.of(context).unfocus();
    final day = await showDateDialog(context, _day);
    if (day != null && mounted) setState(() => _day = day);
  }

  void _toggleTime() {
    FocusScope.of(context).unfocus();
    // 없는 시간을 입력했으면 접지 않는다.
    if (_pickingTime && !_timePicker.currentState!.finishTyping()) return;
    setState(() => _pickingTime = !_pickingTime);
  }

  Future<void> _save() async {
    final timeOk = _timePicker.currentState?.finishTyping() ?? true;
    final title = _title.text.trim();
    setState(() => _titleError = title.isEmpty ? '일정 제목을 입력해주세요.' : null);
    if (!timeOk || title.isEmpty) return;

    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    final saved = await widget.function.save(
      Event(
        id: widget.event?.id ?? '',
        title: title,
        date: _date,
        createdBy: widget.event?.createdBy ?? widget.uid,
      ),
      before: widget.event,
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (saved) {
      Navigator.pop(context);
    } else {
      _messenger.currentState?.showSnackBar(
        const SnackBar(content: Text('일정을 저장하지 못했습니다. 다시 시도해 주세요.')),
      );
    }
  }

  Future<void> _delete() async {
    FocusScope.of(context).unfocus();
    final done = await showDialog<bool>(
      context: context,
      builder: (_) =>
          _DeleteDialog(function: widget.function, event: widget.event!),
    );
    // 실패했으면 캘린더에서 안내한다.
    if (done != null && mounted) Navigator.pop(context, done);
  }

  final _messenger = GlobalKey<ScaffoldMessengerState>();

  @override
  Widget build(BuildContext context) {
    return AppDialog(
      messengerKey: _messenger,
      title: widget.event == null ? '일정 추가' : '일정 수정',
      locked: _saving,
      actions: [
        if (widget.event != null) ...[
          DialogAction('삭제', onPressed: _saving ? null : _delete),
          const Spacer(),
        ],
        DialogAction(
          '취소',
          onPressed: _saving ? null : () => Navigator.pop(context),
        ),
        DialogAction('저장', strong: true, loading: _saving, onPressed: _save),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _title,
            enabled: !_saving,
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(
              labelText: '일정 제목',
              errorText: _titleError,
            ),
            onChanged: (_) {
              if (_titleError != null) setState(() => _titleError = null);
            },
          ),
          const SizedBox(height: 12),
          _Line(
            text: '날짜: ${DateFormat('yyyy-MM-dd').format(_day)}',
            action: '변경',
            onPressed: _saving ? null : _pickDate,
          ),
          _Line(
            text: '시간: ${formatTime(_date)}',
            action: _pickingTime ? '확인' : '변경',
            onPressed: _saving ? null : _toggleTime,
          ),
          if (_pickingTime)
            IgnorePointer(
              ignoring: _saving,
              child: TimePicker(
                key: _timePicker,
                time: _time,
                onChanged: () => setState(() {}),
              ),
            ),
        ],
      ),
    );
  }
}

/// "날짜: 2027-01-09   변경"
class _Line extends StatelessWidget {
  const _Line({required this.text, required this.action, this.onPressed});

  final String text;
  final String action;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(text, style: const TextStyle(fontSize: 15))),
        TextButton(
          onPressed: onPressed,
          style: TextButton.styleFrom(
            foregroundColor: Colors.black,
            padding: const EdgeInsets.only(left: 16),
            alignment: Alignment.centerRight,
          ),
          child: Text(
            action,
            style: const TextStyle(
              fontSize: 14,
              decoration: TextDecoration.underline,
            ),
          ),
        ),
      ],
    );
  }
}

/// 일정 삭제 확인 창. 취소하면 null, 지웠으면 true, 실패하면 false를 돌려준다.
class _DeleteDialog extends StatefulWidget {
  const _DeleteDialog({required this.function, required this.event});

  final CalendarPageFunction function;
  final Event event;

  @override
  State<_DeleteDialog> createState() => _DeleteDialogState();
}

class _DeleteDialogState extends State<_DeleteDialog> {
  bool _deleting = false;

  Future<void> _delete() async {
    setState(() => _deleting = true);
    final done = await widget.function.delete(widget.event);
    if (mounted) Navigator.pop(context, done);
  }

  @override
  Widget build(BuildContext context) {
    return AppDialog(
      title: '일정 삭제',
      locked: _deleting,
      actions: [
        DialogAction(
          '취소',
          onPressed: _deleting ? null : () => Navigator.pop(context),
        ),
        DialogAction('삭제',
            strong: true, loading: _deleting, onPressed: _delete),
      ],
      child: Text('“${widget.event.title}” 일정을 삭제하시겠습니까?'),
    );
  }
}
