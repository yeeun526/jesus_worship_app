import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:table_calendar/table_calendar.dart' show isSameDay;

import '../core/providers/user_provider.dart';
import '../function/calendar_page_function.dart';
import '../function/event.dart';
import '../function/holidays.dart';
import '../function/side_menu_function.dart';
import 'theme_design.dart';
import 'widgets/date_dialogs_design.dart';
import 'widgets/event_dialog_design.dart';
import 'widgets/month_calendar_design.dart';
import 'widgets/side_menu_design.dart';

/// 메인 화면(캘린더)의 모양. 기능은 [CalendarPageFunction]에 있다.
class CalendarPage extends StatefulWidget {
  const CalendarPage({super.key, this.function, this.menu});

  final CalendarPageFunction? function;
  final SideMenuFunction? menu;

  @override
  State<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends State<CalendarPage> {
  late final _function = widget.function ?? CalendarPageFunction();
  late final _menu = widget.menu ?? SideMenuFunction();
  final _sheet = DraggableScrollableController();

  StreamSubscription<List<Event>>? _subscription;

  /// 아직 불러오지 못했으면 null
  List<Event>? _events;
  bool _failed = false;

  DateTime _day = DateUtils.dateOnly(DateTime.now());
  late DateTime _month = _day;

  double _sheetArea = 0;
  bool _sheetLow = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _sheet.dispose();
    super.dispose();
  }

  void _load() {
    _subscription?.cancel();
    _subscription = _function.watchEvents().listen(
      (events) => setState(() {
        _events = events;
        _failed = false;
      }),
      onError: (Object error) {
        debugPrint('일정 불러오기 실패: $error');
        setState(() {
          _events = null;
          _failed = true;
        });
      },
    );
  }

  void _retry() {
    setState(() => _failed = false);
    _load();
  }

  void _setMonth(DateTime month) => setState(() => _month = month);

  void _selectDay(DateTime day) => setState(() => _day = _month = day);

  List<Event> _eventsOn(DateTime day) =>
      [...?_events?.where((event) => isSameDay(event.date, day))];

  void _add() {
    final now = TimeOfDay.now();
    _openDialog(
      DateTime(_day.year, _day.month, _day.day, now.hour, now.minute),
    );
  }

  Future<void> _openDialog(DateTime date, {Event? event}) async {
    final deleted = await showDialog<bool>(
      context: context,
      builder: (_) => EventDialog(
        function: _function,
        date: date,
        event: event,
        uid: context.read<UserProvider>().uid,
      ),
    );
    if (deleted == false && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('일정을 삭제하지 못했습니다. 다시 시도해 주세요.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isTeacher = context.watch<UserProvider>().role == 'admin';
    final landscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;

    return Scaffold(
      // 창에서 키보드를 열어도 뒤의 달력은 움직이지 않는다.
      resizeToAvoidBottomInset: false,
      appBar: AppBar(
        toolbarHeight: landscape ? 48 : null,
        titleSpacing: 0,
        leading: Builder(
          builder: (context) => IconButton(
            tooltip: '메뉴',
            onPressed: () => Scaffold.of(context).openDrawer(),
            icon: const Icon(Icons.menu),
          ),
        ),
        title: const Text('예빛'),
      ),
      drawer: SideMenu(function: _menu),
      body: SafeArea(
        bottom: false,
        child: landscape ? _landscape(isTeacher) : _portrait(isTeacher),
      ),
      floatingActionButton: isTeacher
          ? FloatingActionButton(
              tooltip: '일정 추가',
              onPressed: _add,
              child: const Icon(Icons.add),
            )
          : null,
      bottomNavigationBar: _BottomButtons(
        isTeacher: isTeacher,
        height: landscape ? 52 : 64,
      ),
    );
  }

  // ── 세로: 일정 칸은 끌 때만 움직이고, 내려간 만큼 달력이 커진다 ──

  static const _sheetOpenHeight = 343.0;
  static const _minCalendarHeight = 290.0;

  Widget _portrait(bool isTeacher) {
    return LayoutBuilder(
      builder: (context, box) {
        final area = box.maxHeight;
        // 글자를 크게 쓰는 휴대폰에서도 날짜와 일정 수가 잘리지 않게 한다.
        final scaler = MediaQuery.textScalerOf(context);
        final low = 78 + math.max(0, scaler.scale(29) - 29) * 1.5;
        final open = math.max(
          low + 80,
          math.min(_sheetOpenHeight, area - _minCalendarHeight),
        );
        final lowSize = math.min(.8, low / area);
        final openSize = math.min(1.0, open / area);
        if (_sheetArea != area) {
          _sheetArea = area;
          _keepSheet(lowSize, openSize);
        }

        return Stack(
          children: [
            AnimatedBuilder(
              animation: _sheet,
              child: _calendar(),
              builder: (context, child) {
                final size = _sheet.isAttached
                    ? _sheet.size
                    : (_sheetLow ? lowSize : openSize);
                return Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: math.max(180, area * (1 - size) - 6),
                  child: child!,
                );
              },
            ),
            NotificationListener<DraggableScrollableNotification>(
              onNotification: (notification) {
                _sheetLow = notification.extent < (lowSize + openSize) / 2;
                return true;
              },
              child: DraggableScrollableSheet(
                controller: _sheet,
                initialChildSize: _sheetLow ? lowSize : openSize,
                minChildSize: lowSize,
                maxChildSize: openSize,
                snap: true,
                snapAnimationDuration: const Duration(milliseconds: 220),
                builder: (context, scroll) => DecoratedBox(
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius:
                        BorderRadius.vertical(top: Radius.circular(18)),
                    boxShadow: [
                      BoxShadow(
                        offset: Offset(0, -2),
                        blurRadius: 8,
                        color: Color(0x2E000000),
                      ),
                    ],
                  ),
                  child: Material(
                    type: MaterialType.transparency,
                    child: CustomScrollView(
                      controller: scroll,
                      slivers: [
                        PinnedHeaderSliver(child: _sheetHeader()),
                        ..._eventSlivers(isTeacher),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  /// 화면 크기가 바뀌어도 일정 칸이 올라온 상태나 내려간 상태를 지킨다.
  void _keepSheet(double lowSize, double openSize) {
    final wasLow = _sheetLow;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _sheet.isAttached) {
        _sheet.jumpTo(wasLow ? lowSize : openSize);
      }
    });
  }

  Widget _sheetHeader() {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 36,
              height: 4,
              margin: const EdgeInsets.symmetric(vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFBBBBBB),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          _dayTitle(),
        ],
      ),
    );
  }

  // ── 가로: 왼쪽에 달력, 오른쪽에 일정 ──

  Widget _landscape(bool isTeacher) {
    return Row(
      children: [
        Expanded(child: _calendar()),
        const VerticalDivider(width: 1, color: AppColors.divider),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 12),
              _dayTitle(),
              Expanded(
                child: CustomScrollView(slivers: _eventSlivers(isTeacher)),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ── 달력 ──

  Widget _calendar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Column(
        children: [
          SizedBox(
            height: 42,
            child: Row(
              children: [
                MonthArrow(month: _month, by: -1, onChanged: _setMonth),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: MonthButton(month: _month, onChanged: _setMonth),
                  ),
                ),
                const SizedBox(width: 6),
                OutlinedButton(
                  onPressed: () =>
                      _selectDay(DateUtils.dateOnly(DateTime.now())),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 28),
                    padding: const EdgeInsets.symmetric(horizontal: 11),
                    visualDensity: VisualDensity.compact,
                  ),
                  child: const Text('오늘', style: TextStyle(fontSize: 13)),
                ),
                const Spacer(),
                MonthArrow(month: _month, by: 1, onChanged: _setMonth),
              ],
            ),
          ),
          Expanded(
            child: MonthCalendar(
              month: _month,
              selected: _day,
              onSelected: _selectDay,
              onMonthChanged: _setMonth,
              hasEvent: (day) => _eventsOn(day).isNotEmpty,
            ),
          ),
        ],
      ),
    );
  }

  // ── 고른 날짜의 일정 ──

  Widget _dayTitle() {
    final holiday = holidayName(_day);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 글자를 크게 써도 한 줄에 들어가게 줄인다.
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text.rich(
              TextSpan(
                text: DateFormat('M월 d일 EEEE', 'ko_KR').format(_day),
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                children: [
                  if (holiday != null)
                    TextSpan(
                      text: '  $holiday',
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.sunday,
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (_events != null)
            Text(
              '일정 ${_eventsOn(_day).length}개',
              style: const TextStyle(fontSize: 13, color: AppColors.label),
            ),
          const SizedBox(height: 6),
        ],
      ),
    );
  }

  List<Widget> _eventSlivers(bool isTeacher) {
    if (_failed) {
      return [
        _message([
          const Text('일정을 불러오지 못했습니다.'),
          const SizedBox(height: 14),
          OutlinedButton(onPressed: _retry, child: const Text('다시 시도')),
        ]),
      ];
    }
    if (_events == null) {
      return [
        _message([const CircularProgressIndicator()]),
      ];
    }
    final events = _eventsOn(_day);
    if (events.isEmpty) {
      return [
        _message([
          const Text(
            '등록된 일정이 없습니다.',
            style: TextStyle(color: AppColors.label),
          ),
        ]),
      ];
    }
    return [
      SliverPadding(
        padding: const EdgeInsets.only(bottom: 16),
        sliver: SliverList.builder(
          itemCount: events.length,
          itemBuilder: (context, index) {
            final event = events[index];
            return ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 18),
              title: Text(event.title, style: const TextStyle(fontSize: 15)),
              subtitle: Text(
                formatTime(event.date),
                style: const TextStyle(fontSize: 13, color: AppColors.label),
              ),
              onTap: isTeacher
                  ? () => _openDialog(event.date, event: event)
                  : null,
            );
          },
        ),
      ),
    ];
  }

  Widget _message(List<Widget> children) => SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 32),
          child: Column(children: children),
        ),
      );
}

/// 아래쪽의 음원, 영상, 출석부 버튼. 출석부는 교사에게만 보인다.
class _BottomButtons extends StatelessWidget {
  const _BottomButtons({required this.isTeacher, required this.height});

  final bool isTeacher;
  final double height;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppColors.divider)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: height,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _button(context, '음원', '/audio'),
              _button(context, '영상', '/video'),
              if (isTeacher) _button(context, '출석부', '/attendance_check'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _button(BuildContext context, String label, String route) {
    return OutlinedButton(
      onPressed: () => Navigator.pushNamed(context, route),
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 34),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        visualDensity: VisualDensity.compact,
      ),
      child: Text(label),
    );
  }
}
