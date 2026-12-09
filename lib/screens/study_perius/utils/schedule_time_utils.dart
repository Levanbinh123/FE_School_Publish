class ScheduleTimeUtils {
  // Chuyển thời gian HH:mm thành số phút.
  static int toMinutes(String value) {
    final parts = value.split(':');

    if (parts.length < 2) return 0;

    final hour = int.tryParse(parts[0]) ?? 0;
    final minute = int.tryParse(parts[1]) ?? 0;

    return hour * 60 + minute;
  }

  // Hiển thị thời gian dạng HH:mm.
  static String format(String value) {
    return value.length >= 5 ? value.substring(0, 5) : value;
  }

  // Tìm giờ bắt đầu nhỏ nhất của thời khóa biểu.
  static int getStartMinutes(List<dynamic> schedules, List<dynamic> periods) {
    final values = <int>[
      ...schedules.map((item) => toMinutes(item.startTime as String)),
      ...periods
          .where((item) => item.isActive == true)
          .map((item) => toMinutes(item.startTime as String)),
    ];

    if (values.isEmpty) return 7 * 60;

    final min = values.reduce((a, b) => a < b ? a : b);

    return (min ~/ 60) * 60;
  }

  // Tìm giờ kết thúc lớn nhất của thời khóa biểu.
  static int getEndMinutes(List<dynamic> schedules, List<dynamic> periods) {
    final values = <int>[
      ...schedules.map((item) => toMinutes(item.endTime as String)),
      ...periods
          .where((item) => item.isActive == true)
          .map((item) => toMinutes(item.endTime as String)),
    ];

    if (values.isEmpty) return 17 * 60;

    final max = values.reduce((a, b) => a > b ? a : b);

    return ((max + 59) ~/ 60) * 60;
  }
}
