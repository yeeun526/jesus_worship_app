class Audio {
  const Audio({required this.id, required this.title, required this.url});

  final String id;
  final String title;
  final String url;
}

/// "01:20". 1시간이 넘으면 "1:05:00"이다.
String formatDuration(Duration duration) {
  String two(int number) => number.toString().padLeft(2, '0');
  final minutes = two(duration.inMinutes % 60);
  final seconds = two(duration.inSeconds % 60);
  return duration.inHours > 0
      ? '${duration.inHours}:$minutes:$seconds'
      : '$minutes:$seconds';
}
