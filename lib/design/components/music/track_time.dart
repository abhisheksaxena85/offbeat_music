/// A track time as the design writes it: `m:ss` ("3:42", "0:07"), or
/// `h:mm:ss` from one hour ("1:02:03"). Negative durations read as 0:00.
String formatTrackTime(Duration duration) {
  final total = duration.isNegative ? 0 : duration.inSeconds;
  final hours = total ~/ 3600;
  final minutes = (total % 3600) ~/ 60;
  final seconds = total % 60;
  final ss = seconds.toString().padLeft(2, '0');
  if (hours == 0) return '$minutes:$ss';
  return '$hours:${minutes.toString().padLeft(2, '0')}:$ss';
}
