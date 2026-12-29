import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/theme.dart';
import '../data/app_state.dart';
import '../services/notification_service.dart';
import '../services/prayer_service.dart';
import 'adhan_screen.dart';
import 'audio_center_screen.dart';
import 'qibla_hijri_screen.dart';
import 'quran_screen.dart';
import 'reminders_screen.dart';
import 'support_screen.dart';

class DashboardScreen extends StatefulWidget {
  final AppState appState;
  final void Function(int tabIndex) onNavigateTab;

  const DashboardScreen({
    super.key,
    required this.appState,
    required this.onNavigateTab,
  });

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  static const _channel = MethodChannel('com.sakeenah.sakeenah_app/native');
  late Timer _clockTimer;
  DateTime _now = DateTime.now();

  List<CityLocation> _cities = [];
  CityLocation _city = const CityLocation(
    name: 'القاهرة',
    en: 'Cairo',
    country: 'مصر',
    lat: 30.0444,
    lng: 31.2357,
    method: 'egyptian',
  );
  String _madhab = 'shafi';
  int _clockStyle = 0; // 0 = Classic Emerald, 1 = Compact, 2 = Midnight Gold
  int _salawatToday = 0;
  bool _floatingEnabled = false;

  @override
  void initState() {
    super.initState();
    _loadPrefsAndCities();
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _clockTimer.cancel();
    super.dispose();
  }

  Future<void> _loadPrefsAndCities() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = await rootBundle.loadString('assets/data/world_cities.json');
    final list = (json.decode(raw) as List).map((e) => CityLocation.fromJson(e as Map<String, dynamic>)).toList();
    final savedCityJson = prefs.getString('selected_city');
    CityLocation active = list.first;
    if (savedCityJson != null) {
      active = CityLocation.fromJson(json.decode(savedCityJson) as Map<String, dynamic>);
    }
    if (!mounted) return;
    setState(() {
      _cities = list;
      _city = active;
      _madhab = prefs.getString('madhab') ?? 'shafi';
      _clockStyle = prefs.getInt('clock_style') ?? 0;
      _salawatToday = prefs.getInt('salawat_today') ?? 0;
    });
    _syncNativeWidget();
  }

  Future<void> _syncNativeWidget() async {
    try {
      final ps = PrayerService.instance;
      final next = ps.getNextPrayer(_city, madhab: _madhab);
      final hijri = ps.getHijriDate(_now);
      await _channel.invokeMethod('updateWidgetData', {
        'city': _city.name,
        'nextPrayer': next.arabicName,
        'nextTime': _fmtTime(next.time),
        'hijri': '${hijri.hDay} ${hijri.longMonthName} ${hijri.hYear} هـ',
      });
    } catch (_) {}
  }

  Future<void> _toggleFloatingClock() async {
    try {
      if (!_floatingEnabled) {
        final granted = await _channel.invokeMethod<bool>('requestOverlayPermission') ?? false;
        if (!granted) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('يرجى السماح بإذن الظهور فوق التطبيقات ثم الضغط مرة أخرى')),
            );
          }
          return;
        }
        final next = PrayerService.instance.getNextPrayer(_city, madhab: _madhab);
        await _channel.invokeMethod('startFloatingClock', {
          'city': _city.name,
          'nextPrayer': next.arabicName,
          'nextTime': _fmtTime(next.time),
        });
        setState(() => _floatingEnabled = true);
      } else {
        await _channel.invokeMethod('stopFloatingClock');
        setState(() => _floatingEnabled = false);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذر تشغيل الساعة العائمة: $e')),
        );
      }
    }
  }

  Future<void> _detectGpsLocation() async {
    try {
      LocationPermission perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('لم يتم منح إذن الموقع. يمكنك اختيار المدينة يدوياً.')),
          );
        }
        return;
      }
      final pos = await Geolocator.getCurrentPosition();
      final custom = CityLocation(
        name: 'موقعي الحالي',
        en: 'Current Location',
        country: 'GPS',
        lat: pos.latitude,
        lng: pos.longitude,
        method: _city.method,
      );
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('selected_city', json.encode(custom.toJson()));
      setState(() => _city = custom);
      _syncNativeWidget();
      await NotificationService.instance.schedulePrayerNotifications(
        city: _city,
        adhanEnabled: true,
        qiyamEnabled: true,
        salawatEnabled: true,
        madhab: _madhab,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تعذر تحديد الموقع: $e')));
      }
    }
  }

  void _openCityPicker() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.75,
          maxChildSize: 0.94,
          builder: (_, ctrl) => Column(
            children: [
              const SizedBox(height: 12),
              ListTile(
                leading: const Icon(Icons.my_location_rounded, color: SakeenahTheme.emerald),
                title: const Text('تحديد الموقع تلقائياً (GPS)', style: TextStyle(fontWeight: FontWeight.w700)),
                subtitle: const Text('يتطلب موافقتك على إذن الموقع'),
                onTap: () {
                  Navigator.pop(ctx);
                  _detectGpsLocation();
                },
              ),
              const Divider(),
              Expanded(
                child: ListView.builder(
                  controller: ctrl,
                  itemCount: _cities.length,
                  itemBuilder: (_, i) {
                    final c = _cities[i];
                    return ListTile(
                      title: Text('${c.name} — ${c.country}', style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text(PrayerService.methodNamesAr[c.method] ?? c.method, style: const TextStyle(fontSize: 12)),
                      trailing: _city.name == c.name ? const Icon(Icons.check_circle, color: SakeenahTheme.emerald) : null,
                      onTap: () async {
                        final prefs = await SharedPreferences.getInstance();
                        await prefs.setString('selected_city', json.encode(c.toJson()));
                        if (mounted) setState(() => _city = c);
                        _syncNativeWidget();
                        if (ctx.mounted) Navigator.pop(ctx);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _fmtTime(DateTime dt) {
    final h = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final m = dt.minute.toString().padLeft(2, '0');
    final ampm = dt.hour < 12 ? 'ص' : 'م';
    return '$h:$m $ampm';
  }

  String _fmtClockNow(DateTime dt) {
    final h = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final m = dt.minute.toString().padLeft(2, '0');
    final s = dt.second.toString().padLeft(2, '0');
    final ampm = dt.hour < 12 ? 'ص' : 'م';
    return '$h:$m:$s $ampm';
  }

  String _fmtCountdown(Duration d) {
    final h = d.inHours.toString().padLeft(2, '0');
    final m = (d.inMinutes % 60).toString().padLeft(2, '0');
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final ps = PrayerService.instance;
    final times = ps.getPrayerTimes(_city, date: _now, madhab: _madhab);
    final next = ps.getNextPrayer(_city, madhab: _madhab);
    final hijri = ps.getHijriDate(_now);

    final gradientColors = _clockStyle == 2
        ? const [Color(0xFF141E30), Color(0xFF243B55)]
        : [cs.primary, cs.primary.withValues(alpha: 0.82)];

    return ListView(
      cacheExtent: 600,
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
      children: [
        // Smart Prayer Clock Card
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: gradientColors, begin: Alignment.topRight, end: Alignment.bottomLeft),
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  InkWell(
                    onTap: _openCityPicker,
                    child: Row(
                      children: [
                        const Icon(Icons.location_on_rounded, color: SakeenahTheme.goldLight, size: 17),
                        const SizedBox(width: 4),
                        Text(_city.name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 14)),
                        const Icon(Icons.arrow_drop_down_rounded, color: Colors.white70),
                      ],
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    tooltip: 'تغيير شكل الساعة',
                    icon: const Icon(Icons.palette_outlined, color: Colors.white70, size: 20),
                    onPressed: () async {
                      final nextStyle = (_clockStyle + 1) % 3;
                      final prefs = await SharedPreferences.getInstance();
                      await prefs.setInt('clock_style', nextStyle);
                      setState(() => _clockStyle = nextStyle);
                    },
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                _fmtClockNow(_now),
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontSize: 34, fontWeight: FontWeight.w700),
              ),
              Text(
                '${hijri.hDay} ${hijri.longMonthName} ${hijri.hYear} هـ',
                textAlign: TextAlign.center,
                style: const TextStyle(color: SakeenahTheme.goldLight, fontSize: 13.5, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('الصلاة القادمة: ${next.arabicName}',
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 14)),
                    Text('بعد ${_fmtCountdown(next.remaining)}',
                        style: const TextStyle(color: SakeenahTheme.goldLight, fontWeight: FontWeight.w700, fontSize: 15)),
                  ],
                ),
              ),
              if (_clockStyle != 1) ...[
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _prayerMini('الفجر', _fmtTime(times.fajr)),
                    _prayerMini('الظهر', _fmtTime(times.dhuhr)),
                    _prayerMini('العصر', _fmtTime(times.asr)),
                    _prayerMini('المغرب', _fmtTime(times.maghrib)),
                    _prayerMini('العشاء', _fmtTime(times.isha)),
                  ],
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Quick Tools Row: Floating Clock + Adhan Preview + Qibla
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                icon: Icon(_floatingEnabled ? Icons.picture_in_picture_alt_rounded : Icons.open_in_new_rounded, size: 18),
                label: Text(_floatingEnabled ? 'إخفاء العائمة' : 'الساعة العائمة', style: const TextStyle(fontSize: 12.5)),
                onPressed: _toggleFloatingClock,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                icon: const Icon(Icons.notifications_active_outlined, size: 18),
                label: const Text('شاشة الأذان', style: TextStyle(fontSize: 12.5)),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => AdhanScreen(
                        prayerName: next.arabicName,
                        cityName: _city.name,
                        adhanTime: _fmtTime(next.time),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // Daily Sakeenah Assistant & Salawat Counter
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Icon(Icons.auto_awesome_rounded, color: SakeenahTheme.gold, size: 20),
                    const SizedBox(width: 8),
                    Text('مساعد سكينة اليومي', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, color: cs.primary)),
                  ],
                ),
                const SizedBox(height: 10),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    backgroundColor: SakeenahTheme.gold.withValues(alpha: 0.15),
                    child: const Icon(Icons.favorite_rounded, color: SakeenahTheme.gold, size: 20),
                  ),
                  title: const Text('الصلاة على النبي ﷺ', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
                  subtitle: Text('اليوم: $_salawatToday مرة • اللهم صلِّ وسلم على نبينا محمد'),
                  trailing: FilledButton(
                    onPressed: () async {
                      HapticFeedback.lightImpact();
                      final prefs = await SharedPreferences.getInstance();
                      setState(() => _salawatToday++);
                      await prefs.setInt('salawat_today', _salawatToday);
                    },
                    child: const Text('+1'),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Quick Access Grid
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 2,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          childAspectRatio: 1.9,
          children: [
            _quickCard(
              context,
              icon: Icons.menu_book_rounded,
              title: 'القرآن الكريم',
              subtitle: '114 سورة بدون نت',
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => QuranScreen(appState: widget.appState))),
            ),
            _quickCard(
              context,
              icon: Icons.explore_rounded,
              title: 'القبلة وقيام الليل',
              subtitle: 'البوصلة والتقويم الهجري',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => QiblaHijriScreen(city: _city, madhab: _madhab)),
              ),
            ),
            _quickCard(
              context,
              icon: Icons.auto_stories_rounded,
              title: 'أذكار الصباح والمساء',
              subtitle: 'حصن المسلم والسبحة',
              onTap: () => widget.onNavigateTab(3),
            ),
            _quickCard(
              context,
              icon: Icons.history_edu_rounded,
              title: 'قصص الأنبياء',
              subtitle: '25 نبياً بالتفصيل',
              onTap: () => widget.onNavigateTab(5),
            ),
            _quickCard(
              context,
              icon: Icons.notifications_active_rounded,
              title: 'التنبيهات والتذكيرات',
              subtitle: 'الصلوات والأذكار والنبي ﷺ',
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => RemindersScreen(city: _city))),
            ),
            _quickCard(
              context,
              icon: Icons.graphic_eq_rounded,
              title: 'مركز الصوتيات',
              subtitle: 'المؤذنون ومستوى الصوت',
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AudioCenterScreen())),
            ),
            _quickCard(
              context,
              icon: Icons.support_agent_rounded,
              title: 'الدعم الفني',
              subtitle: 'إرسال مشكلة أو اقتراح',
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SupportScreen())),
            ),
          ],
        ),
      ],
    );
  }

  Widget _prayerMini(String name, String time) {
    return Column(
      children: [
        Text(name, style: const TextStyle(color: Colors.white70, fontSize: 11.5)),
        const SizedBox(height: 2),
        Text(time, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12)),
      ],
    );
  }

  Widget _quickCard(BuildContext context, {required IconData icon, required String title, required String subtitle, required VoidCallback onTap}) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: cs.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: cs.primary, size: 22),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13), maxLines: 1, overflow: TextOverflow.ellipsis),
                    Text(subtitle, style: TextStyle(fontSize: 11, color: cs.onSurface.withValues(alpha: 0.65)), maxLines: 1, overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
