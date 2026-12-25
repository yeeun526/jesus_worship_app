/// 일정 하나
class Event {
  const Event({
    required this.id,
    required this.title,
    required this.date,
    this.createdBy,
  });

  /// 아직 저장하지 않은 새 일정은 빈 글자다.
  final String id;
  final String title;
  final DateTime date;
  final String? createdBy;
}
