import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'prayer_service.dart';

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;
    tz.initializeTimeZones();

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidInit);
    await _plugin.initialize(settings: initSettings);
    _initialized = true;
  }

  Future<bool> requestPermissions() async {
    await init();
    final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    if (android == null) return false;
    final granted = await android.requestNotificationsPermission();
    await android.requestExactAlarmsPermission();
    return granted ?? false;
  }

  Future<void> showInstant({
    required int id,
    required String title,
    required String body,
    bool vibrate = true,
  }) async {
    await init();
    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        'sakeenah_general',
        'تنبيهات من أقوال الرسول',
        channelDescription: 'إشعارات الأذان والأذكار والصلاة على النبي ﷺ',
        importance: Importance.high,
        priority: Priority.high,
        enableVibration: vibrate,
      ),
    );
    await _plugin.show(id: id, title: title, body: body, notificationDetails: details);
  }

  Future<void> schedulePrayerNotifications({
    required CityLocation city,
    required bool adhanEnabled,
    required bool qiyamEnabled,
    required bool salawatEnabled,
    String? overrideMethod,
    String madhab = 'shafi',
  }) async {
    await init();
    await _plugin.cancelAll();

    final now = DateTime.now();
    if (adhanEnabled) {
      final times = PrayerService.instance.getPrayerTimes(
        city,
        date: now,
        overrideMethod: overrideMethod,
        madhab: madhab,
      );
      final map = <int, MapEntry<String, DateTime>>{
        101: MapEntry('حان الآن موعد صلاة الفجر', times.fajr),
        102: MapEntry('حان الآن موعد صلاة الظهر', times.dhuhr),
        103: MapEntry('حان الآن موعد صلاة العصر', times.asr),
        104: MapEntry('حان الآن موعد صلاة المغرب', times.maghrib),
        105: MapEntry('حان الآن موعد صلاة العشاء', times.isha),
      };
      for (final entry in map.entries) {
        final dt = entry.value.value;
        if (dt.isAfter(now)) {
          await _scheduleAt(
            id: entry.key,
            title: 'من أقوال الرسول • ${city.name}',
            body: entry.value.key,
            when: dt,
            channelId: 'sakeenah_adhan',
            channelName: 'مواقيت الصلاة والأذان',
          );
        }
      }
      if (qiyamEnabled) {
        final sunnah = PrayerService.instance.getSunnahTimes(times);
        if (sunnah.lastThirdOfTheNight.isAfter(now)) {
          await _scheduleAt(
            id: 201,
            title: 'قيام الليل والوتر',
            body: 'حان وقت الثلث الأخير من الليل — ركعتان في جوف الليل خير من الدنيا وما فيها.',
            when: sunnah.lastThirdOfTheNight,
            channelId: 'sakeenah_qiyam',
            channelName: 'قيام الليل والوتر',
          );
        }
      }
    }

    if (salawatEnabled) {
      final nextSalawat = now.add(const Duration(hours: 2));
      await _scheduleAt(
        id: 301,
        title: 'صلِّ على النبي محمد ﷺ',
        body: 'اللهم صلِّ وسلّم على نبينا محمد وعلى آله وصحبه أجمعين.',
        when: nextSalawat,
        channelId: 'sakeenah_salawat',
        channelName: 'الصلاة على النبي ﷺ',
      );
    }
  }

  Future<void> _scheduleAt({
    required int id,
    required String title,
    required String body,
    required DateTime when,
    required String channelId,
    required String channelName,
  }) async {
    final tzTime = tz.TZDateTime.from(when, tz.local);
    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        channelId,
        channelName,
        importance: Importance.high,
        priority: Priority.high,
      ),
    );
    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: tzTime,
      notificationDetails: details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }
}
