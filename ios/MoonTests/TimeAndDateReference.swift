// Таблица timeanddate.com для Пскова, декабрь 2026 (МСК), снята 11.12.2026:
// https://www.timeanddate.com/moon/russia/pskov?month=12&year=2026
// https://www.timeanddate.com/sun/russia/pskov?month=12&year=2026
// nil — события в эти сутки нет.

enum TimeAndDateDecember2026 {
    struct Row { let moonrise: String?; let moonset: String?; let sunrise: String?; let sunset: String? }
    static let rows: [(Int, Row)] = [
        (1, Row(moonrise: nil, moonset: "13:51", sunrise: "09:24", sunset: "16:25")),
        (2, Row(moonrise: "01:19", moonset: "13:55", sunrise: "09:26", sunset: "16:24")),
        (3, Row(moonrise: "02:45", moonset: "13:59", sunrise: "09:28", sunset: "16:24")),
        (4, Row(moonrise: "04:11", moonset: "14:03", sunrise: "09:30", sunset: "16:23")),
        (5, Row(moonrise: "05:36", moonset: "14:09", sunrise: "09:31", sunset: "16:22")),
        (6, Row(moonrise: "07:02", moonset: "14:18", sunrise: "09:33", sunset: "16:21")),
        (7, Row(moonrise: "08:28", moonset: "14:32", sunrise: "09:34", sunset: "16:20")),
        (8, Row(moonrise: "09:49", moonset: "14:55", sunrise: "09:36", sunset: "16:20")),
        (9, Row(moonrise: "10:56", moonset: "15:35", sunrise: "09:37", sunset: "16:19")),
        (10, Row(moonrise: "11:43", moonset: "16:34", sunrise: "09:39", sunset: "16:19")),
        (11, Row(moonrise: "12:12", moonset: "17:49", sunrise: "09:40", sunset: "16:19")),
        (12, Row(moonrise: "12:29", moonset: "19:10", sunrise: "09:41", sunset: "16:18")),
        (13, Row(moonrise: "12:39", moonset: "20:34", sunrise: "09:42", sunset: "16:18")),
        (14, Row(moonrise: "12:46", moonset: "21:56", sunrise: "09:43", sunset: "16:18")),
        (15, Row(moonrise: "12:51", moonset: "23:17", sunrise: "09:44", sunset: "16:18")),
        (16, Row(moonrise: "12:54", moonset: nil, sunrise: "09:45", sunset: "16:18")),
        (17, Row(moonrise: "12:58", moonset: "00:38", sunrise: "09:46", sunset: "16:18")),
        (18, Row(moonrise: "13:02", moonset: "02:02", sunrise: "09:47", sunset: "16:18")),
        (19, Row(moonrise: "13:08", moonset: "03:30", sunrise: "09:48", sunset: "16:19")),
        (20, Row(moonrise: "13:16", moonset: "05:05", sunrise: "09:48", sunset: "16:19")),
        (21, Row(moonrise: "13:30", moonset: "06:46", sunrise: "09:49", sunset: "16:19")),
        (22, Row(moonrise: "13:56", moonset: "08:28", sunrise: "09:50", sunset: "16:20")),
        (23, Row(moonrise: "14:46", moonset: "09:57", sunrise: "09:50", sunset: "16:20")),
        (24, Row(moonrise: "16:10", moonset: "10:56", sunrise: "09:50", sunset: "16:21")),
        (25, Row(moonrise: "17:55", moonset: "11:27", sunrise: "09:51", sunset: "16:22")),
        (26, Row(moonrise: "19:42", moonset: "11:43", sunrise: "09:51", sunset: "16:23")),
        (27, Row(moonrise: "21:24", moonset: "11:53", sunrise: "09:51", sunset: "16:24")),
        (28, Row(moonrise: "22:59", moonset: "11:59", sunrise: "09:51", sunset: "16:25")),
        (29, Row(moonrise: nil, moonset: "12:04", sunrise: "09:51", sunset: "16:26")),
        (30, Row(moonrise: "00:30", moonset: "12:08", sunrise: "09:51", sunset: "16:27")),
        (31, Row(moonrise: "01:57", moonset: "12:13", sunrise: "09:50", sunset: "16:28")),
    ]
}
