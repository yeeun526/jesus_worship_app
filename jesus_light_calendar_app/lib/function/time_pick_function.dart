/// 시간 고르기의 기능. 스크롤로 고르거나 숫자로 입력한 시간을 기억한다.
class TimePickFunction {
  TimePickFunction(DateTime time)
      : isPm = time.hour >= 12,
        hour = time.hour % 12 == 0 ? 12 : time.hour % 12,
        minute = time.minute;

  bool isPm;

  /// 1~12
  int hour;
  int minute;

  String? hourError;
  String? minuteError;

  bool get isValid => hourError == null && minuteError == null;

  /// 0~23
  int get hour24 => hour % 12 + (isPm ? 12 : 0);

  /// 시 스크롤이 [from]번째에서 [to]번째 칸으로 움직였을 때.
  /// 칸 번호를 12로 나눈 나머지가 시이고, 0은 12시다.
  /// 11시와 12시 사이를 넘어가면 오전·오후가 바뀐다.
  void scrollHour(int from, int to) {
    if (((to / 12).floor() - (from / 12).floor()).isOdd) isPm = !isPm;
    hour = to % 12 == 0 ? 12 : to % 12;
    hourError = null;
  }

  void scrollMinute(int to) {
    minute = to % 60;
    minuteError = null;
  }

  /// 입력한 시. 0은 오전 12시, 13~23은 오후로 바꾼다. 비우면 원래 시간을 둔다.
  void typeHour(String text) {
    hourError = null;
    if (text.isEmpty) return;
    final value = int.tryParse(text);
    if (value == null || value > 23) {
      hourError = '시는 0~23으로 입력해주세요.';
      return;
    }
    if (value == 0) isPm = false;
    if (value > 12) isPm = true;
    hour = value % 12 == 0 ? 12 : value % 12;
  }

  /// 입력한 분. 비우면 원래 시간을 둔다.
  void typeMinute(String text) {
    minuteError = null;
    if (text.isEmpty) return;
    final value = int.tryParse(text);
    if (value == null || value > 59) {
      minuteError = '분은 0~59로 입력해주세요.';
      return;
    }
    minute = value;
  }
}
