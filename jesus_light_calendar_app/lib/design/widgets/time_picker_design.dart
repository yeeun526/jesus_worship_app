import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../function/time_pick_function.dart';
import '../theme_design.dart';
import 'wheel_design.dart';

/// 일정 창 안에서 시간을 고르는 칸. 기능은 [TimePickFunction]에 있다.
class TimePicker extends StatefulWidget {
  const TimePicker({super.key, required this.time, required this.onChanged});

  final TimePickFunction time;
  final VoidCallback onChanged;

  @override
  State<TimePicker> createState() => TimePickerState();
}

class TimePickerState extends State<TimePicker> {
  TimePickFunction get _time => widget.time;

  late final _periodWheel =
      FixedExtentScrollController(initialItem: _time.isPm ? 1 : 0);
  late final _hourWheel =
      FixedExtentScrollController(initialItem: _time.hour % 12);
  late final _minuteWheel =
      FixedExtentScrollController(initialItem: _time.minute);
  late int _hourItem = _hourWheel.initialItem;

  final _hourText = TextEditingController();
  final _minuteText = TextEditingController();
  final _hourFocus = FocusNode();
  final _minuteFocus = FocusNode();
  bool _typingHour = false;
  bool _typingMinute = false;

  /// 입력한 값에 스크롤을 맞추는 동안에는 스크롤이 값을 바꾸지 않는다.
  bool _syncing = false;

  @override
  void initState() {
    super.initState();
    _hourFocus.addListener(() {
      if (!_hourFocus.hasFocus && _typingHour) _finishHour();
    });
    _minuteFocus.addListener(() {
      if (!_minuteFocus.hasFocus && _typingMinute) _finishMinute();
    });
  }

  @override
  void dispose() {
    for (final controller in [_periodWheel, _hourWheel, _minuteWheel]) {
      controller.dispose();
    }
    _hourText.dispose();
    _minuteText.dispose();
    _hourFocus.dispose();
    _minuteFocus.dispose();
    super.dispose();
  }

  /// 입력하던 숫자를 시간에 반영한다. 없는 시간이면 false.
  bool finishTyping() {
    if (_typingHour) _finishHour();
    if (_typingMinute) _finishMinute();
    return _time.isValid;
  }

  void _startHour() {
    _hourText.value = _selected('${_time.hour}');
    setState(() => _typingHour = true);
    _hourFocus.requestFocus();
  }

  void _startMinute() {
    _minuteText.value = _selected('${_time.minute}'.padLeft(2, '0'));
    setState(() => _typingMinute = true);
    _minuteFocus.requestFocus();
  }

  TextEditingValue _selected(String text) => TextEditingValue(
        text: text,
        selection: TextSelection(baseOffset: 0, extentOffset: text.length),
      );

  void _finishHour() {
    _time.typeHour(_hourText.text);
    if (_time.hourError == null) {
      _typingHour = false;
      _syncing = true;
      // 같은 바퀴 안에서 움직여 오전·오후가 함께 바뀌지 않게 한다.
      _hourItem = (_hourItem / 12).floor() * 12 + _time.hour % 12;
      _hourWheel.jumpToItem(_hourItem);
      _periodWheel.jumpToItem(_time.isPm ? 1 : 0);
      _syncing = false;
    }
    _changed();
  }

  void _finishMinute() {
    _time.typeMinute(_minuteText.text);
    if (_time.minuteError == null) {
      _typingMinute = false;
      _syncing = true;
      _minuteWheel.jumpToItem(
          (_minuteWheel.selectedItem / 60).floor() * 60 + _time.minute);
      _syncing = false;
    }
    _changed();
  }

  void _changed() {
    if (mounted) setState(() {});
    widget.onChanged();
  }

  void _scrollPeriod(int item) {
    if (_syncing) return;
    _time.isPm = item == 1;
    _changed();
  }

  void _scrollHour(int item) {
    if (_syncing) return;
    final wasPm = _time.isPm;
    _time.scrollHour(_hourItem, item);
    _hourItem = item;
    _typingHour = false;
    if (_time.isPm != wasPm) {
      _periodWheel.animateToItem(
        _time.isPm ? 1 : 0,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
      );
    }
    _changed();
  }

  void _scrollMinute(int item) {
    if (_syncing) return;
    _time.scrollMinute(item);
    _typingMinute = false;
    _changed();
  }

  @override
  Widget build(BuildContext context) {
    final errors = [_time.hourError, _time.minuteError].nonNulls;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        WheelRow(
          children: [
            Wheel(
              label: '오전 오후',
              controller: _periodWheel,
              items: const ['오전', '오후'],
              onChanged: _scrollPeriod,
            ),
            _typable(
              Wheel(
                label: '시',
                controller: _hourWheel,
                items: ['12', for (var i = 1; i < 12; i++) '$i'],
                loop: true,
                onChanged: _scrollHour,
                onTapSelected: _startHour,
              ),
              typing: _typingHour,
              label: '시 입력',
              text: _hourText,
              focus: _hourFocus,
              wrong: _time.hourError != null,
              onDone: _finishHour,
            ),
            _typable(
              Wheel(
                label: '분',
                controller: _minuteWheel,
                items: [for (var i = 0; i < 60; i++) '$i'.padLeft(2, '0')],
                loop: true,
                onChanged: _scrollMinute,
                onTapSelected: _startMinute,
              ),
              typing: _typingMinute,
              label: '분 입력',
              text: _minuteText,
              focus: _minuteFocus,
              wrong: _time.minuteError != null,
              onDone: _finishMinute,
            ),
          ],
        ),
        for (final error in errors)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              error,
              style: const TextStyle(color: AppColors.error, fontSize: 13),
            ),
          ),
      ],
    );
  }

  /// 가운데 숫자를 누르면 그 자리에 입력 칸이 나온다.
  Widget _typable(
    Widget wheel, {
    required bool typing,
    required String label,
    required TextEditingController text,
    required FocusNode focus,
    required bool wrong,
    required VoidCallback onDone,
  }) {
    final color = wrong ? AppColors.error : const Color(0xFF333333);
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: BorderSide(color: color, width: 2),
    );
    return Stack(
      alignment: Alignment.center,
      children: [
        wheel,
        if (typing)
          SizedBox(
            width: 56,
            height: Wheel.rowHeight,
            child: Semantics(
              label: label,
              child: TextField(
                controller: text,
                focusNode: focus,
                autofocus: true,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.done,
                textAlign: TextAlign.center,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(2),
                ],
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: wrong ? AppColors.error : Colors.black,
                ),
                decoration: InputDecoration(
                  isDense: true,
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: EdgeInsets.zero,
                  enabledBorder: border,
                  focusedBorder: border,
                ),
                onEditingComplete: () {
                  onDone();
                  focus.unfocus();
                },
              ),
            ),
          ),
      ],
    );
  }
}
