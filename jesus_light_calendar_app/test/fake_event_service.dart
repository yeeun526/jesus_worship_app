import 'dart:async';

import 'package:jesus_light_calendar_app/function/calendar_page_function.dart';
import 'package:jesus_light_calendar_app/function/event.dart';

/// Firebase 없이 일정을 흉내 낸다.
class FakeEventService implements EventService {
  FakeEventService([this.events = const []]);

  List<Event> events;
  bool loadFails = false;
  bool writeFails = false;

  /// 일정을 불러오려고 연결한 횟수
  int watchCount = 0;
  final writes = <String>[];
  Event? lastSaved;

  StreamController<List<Event>>? _controller;

  @override
  Stream<List<Event>> watch() {
    watchCount++;
    final controller = _controller = StreamController<List<Event>>();
    loadFails ? controller.addError('offline') : controller.add(events);
    return controller.stream;
  }

  /// 다른 사람이 일정을 바꾼 것처럼 새 목록을 보낸다.
  void push(List<Event> changed) => _controller!.add(changed);

  Future<void> _write(String what, [Event? event]) async {
    writes.add(what);
    if (writeFails) throw 'offline';
    lastSaved = event;
  }

  @override
  Future<void> add(Event event) => _write('추가', event);

  @override
  Future<void> update(Event event) => _write('수정', event);

  @override
  Future<void> delete(String id) => _write('삭제 $id');
}
