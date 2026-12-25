import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import 'event.dart';

/// 일정에 관해 Firebase와 직접 주고받는 일만 한다.
class EventService {
  CollectionReference<Map<String, dynamic>> get _events =>
      FirebaseFirestore.instance.collection('events');

  /// 일정 전체. 누가 바꾸면 새 목록이 다시 온다.
  Stream<List<Event>> watch() => _events
          .orderBy('date')
          .snapshots(includeMetadataChanges: true)
          .map((snapshot) {
        // 인터넷이 끊겼고 휴대폰에 저장된 일정도 없으면 "일정 없음"으로 볼 수 없다.
        if (snapshot.docs.isEmpty && snapshot.metadata.isFromCache) {
          throw FirebaseException(
              plugin: 'cloud_firestore', code: 'unavailable');
        }
        return [
          for (final doc in snapshot.docs)
            Event(
              id: doc.id,
              title: doc.data()['title'] as String? ?? '',
              date: (doc.data()['date'] as Timestamp).toDate(),
              createdBy: doc.data()['createdBy'] as String?,
            ),
        ];
      });

  Future<void> add(Event event) => _write((transaction) => transaction.set(
        _events.doc(),
        {..._data(event), 'createdBy': event.createdBy},
      ));

  Future<void> update(Event event) => _write(
      (transaction) => transaction.update(_events.doc(event.id), _data(event)));

  Future<void> delete(String id) =>
      _write((transaction) => transaction.delete(_events.doc(id)));

  Map<String, dynamic> _data(Event event) =>
      {'title': event.title, 'date': Timestamp.fromDate(event.date)};

  /// 보통의 저장은 인터넷이 끊기면 실패하지 않고 계속 기다린다.
  /// 실패를 바로 알릴 수 있게, 서버에 닿아야만 끝나는 트랜잭션으로 저장한다.
  Future<void> _write(void Function(Transaction) change) =>
      FirebaseFirestore.instance.runTransaction(
        (transaction) async => change(transaction),
        timeout: const Duration(seconds: 10),
      );
}

/// 캘린더 화면의 기능
class CalendarPageFunction {
  CalendarPageFunction({EventService? events})
      : _events = events ?? EventService();

  final EventService _events;

  Stream<List<Event>> watchEvents() => _events.watch();

  /// 새 일정이면 추가하고, 있던 일정([before])이면 고친다. 실패하면 false.
  Future<bool> save(Event event, {Event? before}) {
    if (before == null) return _try(() => _events.add(event));
    if (event.title == before.title && event.date == before.date) {
      return Future.value(true); // 바꾼 것이 없으면 저장하지 않는다.
    }
    return _try(() => _events.update(event));
  }

  /// 실패하면 false
  Future<bool> delete(Event event) => _try(() => _events.delete(event.id));

  Future<bool> _try(Future<void> Function() action) async {
    try {
      await action();
      return true;
    } catch (error) {
      debugPrint('일정 저장 실패: $error');
      return false;
    }
  }
}

/// "오후 4:00"
String formatTime(DateTime time) {
  final period = time.hour < 12 ? '오전' : '오후';
  final hour = time.hour % 12 == 0 ? 12 : time.hour % 12;
  return '$period $hour:${time.minute.toString().padLeft(2, '0')}';
}
