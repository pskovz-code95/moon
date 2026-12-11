import Foundation

/// Город из встроенного списка. Интернет не нужен.
struct City: Identifiable, Hashable {
    let id: String
    let name: String
    let country: String
    let latitude: Double
    let longitude: Double
    var point: GeoPoint { GeoPoint(latitude: latitude, longitude: longitude) }
}

enum Places {
    static let pskov = City(id: "pskov", name: "Псков", country: "Россия", latitude: 57.8136, longitude: 28.3496)

    /// Псков первым, дальше города России, затем крупные города мира.
    static let all: [City] = [
        pskov,
        City(id: "ostrov", name: "Остров", country: "Россия", latitude: 57.3450, longitude: 28.3428),
        City(id: "velikie-luki", name: "Великие Луки", country: "Россия", latitude: 56.3400, longitude: 30.5450),
        City(id: "pechory", name: "Печоры", country: "Россия", latitude: 57.8146, longitude: 27.6086),
        City(id: "porkhov", name: "Порхов", country: "Россия", latitude: 57.7700, longitude: 29.5567),
        City(id: "moscow", name: "Москва", country: "Россия", latitude: 55.7558, longitude: 37.6173),
        City(id: "spb", name: "Санкт-Петербург", country: "Россия", latitude: 59.9343, longitude: 30.3351),
        City(id: "velikiy-novgorod", name: "Великий Новгород", country: "Россия", latitude: 58.5215, longitude: 31.2755),
        City(id: "kaliningrad", name: "Калининград", country: "Россия", latitude: 54.7104, longitude: 20.4522),
        City(id: "smolensk", name: "Смоленск", country: "Россия", latitude: 54.7826, longitude: 32.0453),
        City(id: "tver", name: "Тверь", country: "Россия", latitude: 56.8587, longitude: 35.9176),
        City(id: "yaroslavl", name: "Ярославль", country: "Россия", latitude: 57.6261, longitude: 39.8845),
        City(id: "vologda", name: "Вологда", country: "Россия", latitude: 59.2205, longitude: 39.8915),
        City(id: "petrozavodsk", name: "Петрозаводск", country: "Россия", latitude: 61.7849, longitude: 34.3469),
        City(id: "murmansk", name: "Мурманск", country: "Россия", latitude: 68.9585, longitude: 33.0827),
        City(id: "arkhangelsk", name: "Архангельск", country: "Россия", latitude: 64.5393, longitude: 40.5187),
        City(id: "nizhny-novgorod", name: "Нижний Новгород", country: "Россия", latitude: 56.3269, longitude: 44.0059),
        City(id: "kazan", name: "Казань", country: "Россия", latitude: 55.7963, longitude: 49.1088),
        City(id: "samara", name: "Самара", country: "Россия", latitude: 53.1959, longitude: 50.1002),
        City(id: "volgograd", name: "Волгоград", country: "Россия", latitude: 48.7080, longitude: 44.5133),
        City(id: "voronezh", name: "Воронеж", country: "Россия", latitude: 51.6720, longitude: 39.1843),
        City(id: "rostov", name: "Ростов-на-Дону", country: "Россия", latitude: 47.2357, longitude: 39.7015),
        City(id: "krasnodar", name: "Краснодар", country: "Россия", latitude: 45.0355, longitude: 38.9753),
        City(id: "sochi", name: "Сочи", country: "Россия", latitude: 43.5855, longitude: 39.7231),
        City(id: "simferopol", name: "Симферополь", country: "Россия", latitude: 44.9521, longitude: 34.1024),
        City(id: "ufa", name: "Уфа", country: "Россия", latitude: 54.7388, longitude: 55.9721),
        City(id: "perm", name: "Пермь", country: "Россия", latitude: 58.0105, longitude: 56.2502),
        City(id: "yekaterinburg", name: "Екатеринбург", country: "Россия", latitude: 56.8389, longitude: 60.6057),
        City(id: "chelyabinsk", name: "Челябинск", country: "Россия", latitude: 55.1644, longitude: 61.4368),
        City(id: "omsk", name: "Омск", country: "Россия", latitude: 54.9885, longitude: 73.3242),
        City(id: "novosibirsk", name: "Новосибирск", country: "Россия", latitude: 55.0084, longitude: 82.9357),
        City(id: "tomsk", name: "Томск", country: "Россия", latitude: 56.4846, longitude: 84.9476),
        City(id: "krasnoyarsk", name: "Красноярск", country: "Россия", latitude: 56.0153, longitude: 92.8932),
        City(id: "irkutsk", name: "Иркутск", country: "Россия", latitude: 52.2870, longitude: 104.3050),
        City(id: "yakutsk", name: "Якутск", country: "Россия", latitude: 62.0355, longitude: 129.6755),
        City(id: "khabarovsk", name: "Хабаровск", country: "Россия", latitude: 48.4827, longitude: 135.0838),
        City(id: "vladivostok", name: "Владивосток", country: "Россия", latitude: 43.1155, longitude: 131.8855),
        City(id: "magadan", name: "Магадан", country: "Россия", latitude: 59.5682, longitude: 150.8085),
        City(id: "petropavlovsk", name: "Петропавловск-Камчатский", country: "Россия", latitude: 53.0370, longitude: 158.6559),
        City(id: "minsk", name: "Минск", country: "Беларусь", latitude: 53.9006, longitude: 27.5590),
        City(id: "gomel", name: "Гомель", country: "Беларусь", latitude: 52.4412, longitude: 30.9878),
        City(id: "riga", name: "Рига", country: "Латвия", latitude: 56.9496, longitude: 24.1052),
        City(id: "tallinn", name: "Таллин", country: "Эстония", latitude: 59.4370, longitude: 24.7536),
        City(id: "tartu", name: "Тарту", country: "Эстония", latitude: 58.3780, longitude: 26.7290),
        City(id: "vilnius", name: "Вильнюс", country: "Литва", latitude: 54.6872, longitude: 25.2797),
        City(id: "helsinki", name: "Хельсинки", country: "Финляндия", latitude: 60.1699, longitude: 24.9384),
        City(id: "kyiv", name: "Киев", country: "Украина", latitude: 50.4501, longitude: 30.5234),
        City(id: "astana", name: "Астана", country: "Казахстан", latitude: 51.1694, longitude: 71.4491),
        City(id: "almaty", name: "Алматы", country: "Казахстан", latitude: 43.2220, longitude: 76.8512),
        City(id: "tashkent", name: "Ташкент", country: "Узбекистан", latitude: 41.2995, longitude: 69.2401),
        City(id: "baku", name: "Баку", country: "Азербайджан", latitude: 40.4093, longitude: 49.8671),
        City(id: "tbilisi", name: "Тбилиси", country: "Грузия", latitude: 41.7151, longitude: 44.8271),
        City(id: "yerevan", name: "Ереван", country: "Армения", latitude: 40.1792, longitude: 44.4991),
        City(id: "istanbul", name: "Стамбул", country: "Турция", latitude: 41.0082, longitude: 28.9784),
        City(id: "antalya", name: "Анталья", country: "Турция", latitude: 36.8969, longitude: 30.7133),
        City(id: "berlin", name: "Берлин", country: "Германия", latitude: 52.5200, longitude: 13.4050),
        City(id: "warsaw", name: "Варшава", country: "Польша", latitude: 52.2297, longitude: 21.0122),
        City(id: "prague", name: "Прага", country: "Чехия", latitude: 50.0755, longitude: 14.4378),
        City(id: "vienna", name: "Вена", country: "Австрия", latitude: 48.2082, longitude: 16.3738),
        City(id: "rome", name: "Рим", country: "Италия", latitude: 41.9028, longitude: 12.4964),
        City(id: "paris", name: "Париж", country: "Франция", latitude: 48.8566, longitude: 2.3522),
        City(id: "london", name: "Лондон", country: "Великобритания", latitude: 51.5074, longitude: -0.1278),
        City(id: "madrid", name: "Мадрид", country: "Испания", latitude: 40.4168, longitude: -3.7038),
        City(id: "athens", name: "Афины", country: "Греция", latitude: 37.9838, longitude: 23.7275),
        City(id: "cairo", name: "Каир", country: "Египет", latitude: 30.0444, longitude: 31.2357),
        City(id: "dubai", name: "Дубай", country: "ОАЭ", latitude: 25.2048, longitude: 55.2708),
        City(id: "delhi", name: "Дели", country: "Индия", latitude: 28.6139, longitude: 77.2090),
        City(id: "bangkok", name: "Бангкок", country: "Таиланд", latitude: 13.7563, longitude: 100.5018),
        City(id: "beijing", name: "Пекин", country: "Китай", latitude: 39.9042, longitude: 116.4074),
        City(id: "tokyo", name: "Токио", country: "Япония", latitude: 35.6762, longitude: 139.6503),
        City(id: "sydney", name: "Сидней", country: "Австралия", latitude: -33.8688, longitude: 151.2093),
        City(id: "new-york", name: "Нью-Йорк", country: "США", latitude: 40.7128, longitude: -74.0060),
        City(id: "los-angeles", name: "Лос-Анджелес", country: "США", latitude: 34.0522, longitude: -118.2437),
        City(id: "rio", name: "Рио-де-Жанейро", country: "Бразилия", latitude: -22.9068, longitude: -43.1729),
        City(id: "buenos-aires", name: "Буэнос-Айрес", country: "Аргентина", latitude: -34.6037, longitude: -58.3816),
        City(id: "cape-town", name: "Кейптаун", country: "ЮАР", latitude: -33.9249, longitude: 18.4241),
    ]

    static func city(id: String) -> City? { all.first { $0.id == id } }

    /// Ближайший город из списка и расстояние до него в километрах.
    static func nearest(to p: GeoPoint) -> (City, Double) {
        var best = pskov
        var bestKm = Double.greatestFiniteMagnitude
        for c in all {
            let km = distanceKm(p, c.point)
            if km < bestKm { best = c; bestKm = km }
        }
        return (best, bestKm)
    }

    static func distanceKm(_ a: GeoPoint, _ b: GeoPoint) -> Double {
        let d2r = Double.pi / 180
        let dLat = (b.latitude - a.latitude) * d2r
        let dLon = (b.longitude - a.longitude) * d2r
        let h = sin(dLat / 2) * sin(dLat / 2)
            + cos(a.latitude * d2r) * cos(b.latitude * d2r) * sin(dLon / 2) * sin(dLon / 2)
        return 2 * 6371 * asin(min(1, sqrt(h)))
    }

    static func coordinateText(_ p: GeoPoint) -> String {
        func num(_ x: Double) -> String { String(format: "%.2f", abs(x)).replacingOccurrences(of: ".", with: ",") }
        let ns = p.latitude >= 0 ? "с. ш." : "ю. ш."
        let ew = p.longitude >= 0 ? "в. д." : "з. д."
        return "\(num(p.latitude))° \(ns), \(num(p.longitude))° \(ew)"
    }
}

/// Русские названия часовых поясов (город, по которому назван пояс).
enum TimeZoneNames {
    static let ru: [String: String] = [
        "Europe/Moscow": "Москва", "Europe/Kaliningrad": "Калининград", "Europe/Samara": "Самара",
        "Europe/Volgograd": "Волгоград", "Europe/Saratov": "Саратов", "Europe/Ulyanovsk": "Ульяновск",
        "Europe/Astrakhan": "Астрахань", "Europe/Kirov": "Киров", "Europe/Simferopol": "Симферополь",
        "Asia/Yekaterinburg": "Екатеринбург", "Asia/Omsk": "Омск", "Asia/Novosibirsk": "Новосибирск",
        "Asia/Barnaul": "Барнаул", "Asia/Tomsk": "Томск", "Asia/Novokuznetsk": "Новокузнецк",
        "Asia/Krasnoyarsk": "Красноярск", "Asia/Irkutsk": "Иркутск", "Asia/Chita": "Чита",
        "Asia/Yakutsk": "Якутск", "Asia/Khandyga": "Хандыга", "Asia/Vladivostok": "Владивосток",
        "Asia/Ust-Nera": "Усть-Нера", "Asia/Magadan": "Магадан", "Asia/Sakhalin": "Сахалин",
        "Asia/Srednekolymsk": "Среднеколымск", "Asia/Kamchatka": "Камчатка", "Asia/Anadyr": "Анадырь",
        "Europe/Minsk": "Минск", "Europe/Riga": "Рига", "Europe/Tallinn": "Таллин", "Europe/Vilnius": "Вильнюс",
        "Europe/Helsinki": "Хельсинки", "Europe/Kiev": "Киев", "Europe/Kyiv": "Киев", "Europe/Chisinau": "Кишинёв",
        "Europe/Warsaw": "Варшава", "Europe/Berlin": "Берлин", "Europe/Prague": "Прага", "Europe/Vienna": "Вена",
        "Europe/Budapest": "Будапешт", "Europe/Bucharest": "Бухарест", "Europe/Sofia": "София",
        "Europe/Belgrade": "Белград", "Europe/Athens": "Афины", "Europe/Istanbul": "Стамбул",
        "Europe/Rome": "Рим", "Europe/Paris": "Париж", "Europe/Madrid": "Мадрид", "Europe/Lisbon": "Лиссабон",
        "Europe/London": "Лондон", "Europe/Dublin": "Дублин", "Europe/Amsterdam": "Амстердам",
        "Europe/Brussels": "Брюссель", "Europe/Zurich": "Цюрих", "Europe/Stockholm": "Стокгольм",
        "Europe/Oslo": "Осло", "Europe/Copenhagen": "Копенгаген",
        "Asia/Tbilisi": "Тбилиси", "Asia/Yerevan": "Ереван", "Asia/Baku": "Баку",
        "Asia/Almaty": "Алматы", "Asia/Qyzylorda": "Кызылорда", "Asia/Aqtobe": "Актобе", "Asia/Aqtau": "Актау",
        "Asia/Oral": "Уральск", "Asia/Tashkent": "Ташкент", "Asia/Samarkand": "Самарканд",
        "Asia/Bishkek": "Бишкек", "Asia/Dushanbe": "Душанбе", "Asia/Ashgabat": "Ашхабад",
        "Asia/Ulaanbaatar": "Улан-Батор", "Asia/Shanghai": "Шанхай", "Asia/Hong_Kong": "Гонконг",
        "Asia/Tokyo": "Токио", "Asia/Seoul": "Сеул", "Asia/Bangkok": "Бангкок", "Asia/Ho_Chi_Minh": "Хошимин",
        "Asia/Singapore": "Сингапур", "Asia/Kolkata": "Калькутта", "Asia/Dubai": "Дубай",
        "Asia/Tehran": "Тегеран", "Asia/Jerusalem": "Иерусалим", "Asia/Riyadh": "Эр-Рияд",
        "Africa/Cairo": "Каир", "Africa/Johannesburg": "Йоханнесбург", "Africa/Lagos": "Лагос",
        "Africa/Nairobi": "Найроби", "America/New_York": "Нью-Йорк", "America/Chicago": "Чикаго",
        "America/Denver": "Денвер", "America/Los_Angeles": "Лос-Анджелес", "America/Toronto": "Торонто",
        "America/Vancouver": "Ванкувер", "America/Mexico_City": "Мехико", "America/Sao_Paulo": "Сан-Паулу",
        "America/Argentina/Buenos_Aires": "Буэнос-Айрес", "America/Havana": "Гавана",
        "Australia/Sydney": "Сидней", "Australia/Melbourne": "Мельбурн", "Australia/Perth": "Перт",
        "Pacific/Auckland": "Окленд", "Pacific/Honolulu": "Гонолулу", "Atlantic/Reykjavik": "Рейкьявик",
        "GMT": "Гринвич", "UTC": "UTC",
    ]

    static func name(_ tz: TimeZone) -> String {
        if let n = ru[tz.identifier] { return n }
        let last = tz.identifier.split(separator: "/").last.map(String.init) ?? tz.identifier
        return last.replacingOccurrences(of: "_", with: " ")
    }

    /// «UTC+3», «UTC+5:30», «UTC−4» на текущий момент.
    static func offset(_ tz: TimeZone, at date: Date = Date()) -> String {
        let s = tz.secondsFromGMT(for: date)
        if s == 0 { return "UTC" }
        let sign = s > 0 ? "+" : "−"
        let h = abs(s) / 3600, m = abs(s) % 3600 / 60
        return m == 0 ? "UTC\(sign)\(h)" : String(format: "UTC%@%d:%02d", sign, h, m)
    }

    static func title(_ tz: TimeZone, at date: Date = Date()) -> String {
        "\(name(tz)) (\(offset(tz, at: date)))"
    }
}
