/// [at] as the executions API takes the time of a scheduled run: in UTC and
/// rounded up to a whole minute. The server refuses a time with seconds.
String scheduledExecutionTime(DateTime at) {
  final utc = at.toUtc();
  final minute = DateTime.utc(
    utc.year,
    utc.month,
    utc.day,
    utc.hour,
    utc.minute,
  );
  return (minute == utc ? minute : minute.add(const Duration(minutes: 1)))
      .toIso8601String();
}
