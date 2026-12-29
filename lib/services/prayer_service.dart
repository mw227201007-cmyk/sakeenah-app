import 'package:adhan/adhan.dart';
import 'package:hijri/hijri_calendar.dart';

class CityLocation {
  final String name;
  final String en;
  final String country;
  final double lat;
  final double lng;
  final String method;

  const CityLocation({
    required this.name,
    required this.en,
    required this.country,
    required this.lat,
    required this.lng,
    required this.method,
  });

  factory CityLocation.fromJson(Map<String, dynamic> j) => CityLocation(
        name: j['name'] as String,
        en: (j['en'] as String?) ?? '',
        country: (j['country'] as String?) ?? '',
        lat: (j['lat'] as num).toDouble(),
        lng: (j['lng'] as num).toDouble(),
        method: (j['method'] as String?) ?? 'egyptian',
      );

  Map<String, dynamic> toJson() => {
        'name': name,
        'en': en,
        'country': country,
        'lat': lat,
        'lng': lng,
        'method': method,
      };
}

class NextPrayerInfo {
  final Prayer prayer;
  final String arabicName;
  final String englishName;
  final DateTime time;
  final Duration remaining;

  const NextPrayerInfo({
    required this.prayer,
    required this.arabicName,
    required this.englishName,
    required this.time,
    required this.remaining,
  });
}

class PrayerService {
  PrayerService._();
  static final PrayerService instance = PrayerService._();

  static const Map<String, String> methodNamesAr = {
    'egyptian': 'الهيئة المصرية العامة للمساحة',
    'umm_al_qura': 'أم القرى (مكة المكرمة)',
    'mwl': 'رابطة العالم الإسلامي',
    'isna': 'أمريكا الشمالية (ISNA)',
    'karachi': 'جامعة العلوم الإسلامية (كراتشي)',
    'dubai': 'دبي / الإمارات',
    'qatar': 'قطر',
    'kuwait': 'الكويت',
    'singapore': 'سنغافورة / ماليزيا / إندونيسيا',
    'turkey': 'رئاسة الشؤون الدينية (تركيا)',
  };

  CalculationParameters _paramsFor(String method, String madhabKey) {
    CalculationParameters params;
    switch (method) {
      case 'umm_al_qura':
        params = CalculationMethod.umm_al_qura.getParameters();
        break;
      case 'mwl':
        params = CalculationMethod.muslim_world_league.getParameters();
        break;
      case 'isna':
        params = CalculationMethod.north_america.getParameters();
        break;
      case 'karachi':
        params = CalculationMethod.karachi.getParameters();
        break;
      case 'dubai':
        params = CalculationMethod.dubai.getParameters();
        break;
      case 'qatar':
        params = CalculationMethod.qatar.getParameters();
        break;
      case 'kuwait':
        params = CalculationMethod.kuwait.getParameters();
        break;
      case 'singapore':
        params = CalculationMethod.singapore.getParameters();
        break;
      case 'turkey':
        params = CalculationMethod.turkey.getParameters();
        break;
      case 'egyptian':
      default:
        params = CalculationMethod.egyptian.getParameters();
        break;
    }
    params.madhab = madhabKey == 'hanafi' ? Madhab.hanafi : Madhab.shafi;
    return params;
  }

  PrayerTimes getPrayerTimes(
    CityLocation city, {
    DateTime? date,
    String? overrideMethod,
    String madhab = 'shafi',
  }) {
    final target = date ?? DateTime.now();
    final coords = Coordinates(city.lat, city.lng);
    final params = _paramsFor(overrideMethod ?? city.method, madhab);
    return PrayerTimes(coords, DateComponents.from(target), params);
  }

  SunnahTimes getSunnahTimes(PrayerTimes times) => SunnahTimes(times);

  double getQiblaDirection(CityLocation city) =>
      Qibla(Coordinates(city.lat, city.lng)).direction;

  static String prayerNameAr(Prayer p) {
    switch (p) {
      case Prayer.fajr:
        return 'الفجر';
      case Prayer.sunrise:
        return 'الشروق';
      case Prayer.dhuhr:
        return 'الظهر';
      case Prayer.asr:
        return 'العصر';
      case Prayer.maghrib:
        return 'المغرب';
      case Prayer.isha:
        return 'العشاء';
      case Prayer.none:
        return 'الفجر';
    }
  }

  static String prayerNameEn(Prayer p) {
    switch (p) {
      case Prayer.fajr:
        return 'Fajr';
      case Prayer.sunrise:
        return 'Sunrise';
      case Prayer.dhuhr:
        return 'Dhuhr';
      case Prayer.asr:
        return 'Asr';
      case Prayer.maghrib:
        return 'Maghrib';
      case Prayer.isha:
        return 'Isha';
      case Prayer.none:
        return 'Fajr';
    }
  }

  NextPrayerInfo getNextPrayer(
    CityLocation city, {
    String? overrideMethod,
    String madhab = 'shafi',
  }) {
    final now = DateTime.now();
    final today = getPrayerTimes(city, date: now, overrideMethod: overrideMethod, madhab: madhab);
    var next = today.nextPrayer();
    DateTime? nextTime = next == Prayer.none ? null : today.timeForPrayer(next);

    if (next == Prayer.none || nextTime == null || !nextTime.isAfter(now)) {
      final tomorrow = getPrayerTimes(
        city,
        date: now.add(const Duration(days: 1)),
        overrideMethod: overrideMethod,
        madhab: madhab,
      );
      next = Prayer.fajr;
      nextTime = tomorrow.fajr;
    }

    return NextPrayerInfo(
      prayer: next,
      arabicName: prayerNameAr(next),
      englishName: prayerNameEn(next),
      time: nextTime,
      remaining: nextTime.difference(now),
    );
  }

  HijriCalendar getHijriDate([DateTime? date]) {
    HijriCalendar.setLocal('ar');
    return HijriCalendar.fromDate(date ?? DateTime.now());
  }

  List<String> getIslamicDayBadges(DateTime date) {
    final h = getHijriDate(date);
    final badges = <String>[];
    if (h.hDay == 13 || h.hDay == 14 || h.hDay == 15) {
      badges.add('الأيام البيض');
    }
    if (date.weekday == DateTime.monday) badges.add('صيام الاثنين');
    if (date.weekday == DateTime.thursday) badges.add('صيام الخميس');
    if (date.weekday == DateTime.friday) badges.add('يوم الجمعة المبارك');
    if (h.hMonth == 9) badges.add('شهر رمضان المبارك');
    if (h.hMonth == 10 && h.hDay == 1) badges.add('عيد الفطر المبارك');
    if (h.hMonth == 12 && h.hDay == 9) badges.add('يوم عرفة');
    if (h.hMonth == 12 && h.hDay == 10) badges.add('عيد الأضحى المبارك');
    if (h.hMonth == 1 && h.hDay == 10) badges.add('يوم عاشوراء');
    return badges;
  }
}
