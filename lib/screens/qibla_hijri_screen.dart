import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_compass/flutter_compass.dart';
import '../core/theme.dart';
import '../services/prayer_service.dart';

class QiblaHijriScreen extends StatelessWidget {
  final CityLocation city;
  final String madhab;
  final String? overrideMethod;

  const QiblaHijriScreen({
    super.key,
    required this.city,
    this.madhab = 'shafi',
    this.overrideMethod,
  });

  String _fmtTime(DateTime dt) {
    final h = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final m = dt.minute.toString().padLeft(2, '0');
    final ampm = dt.hour < 12 ? 'ص' : 'م';
    return '$h:$m $ampm';
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final ps = PrayerService.instance;
    final qiblaAngle = ps.getQiblaDirection(city);
    final hijri = ps.getHijriDate();
    final badges = ps.getIslamicDayBadges(DateTime.now());
    final times = ps.getPrayerTimes(city, overrideMethod: overrideMethod, madhab: madhab);
    final sunnah = ps.getSunnahTimes(times);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('القبلة والتقويم وقيام الليل')),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
            children: [
              // Qibla Compass Card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    children: [
                      Text('اتجاه القبلة — ${city.name}',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: cs.primary)),
                      const SizedBox(height: 6),
                      Text(
                        'زاوية القبلة: ${qiblaAngle.toStringAsFixed(1)}° من الشمال',
                        style: TextStyle(fontSize: 13, color: cs.onSurface.withValues(alpha: 0.7)),
                      ),
                      const SizedBox(height: 18),
                      StreamBuilder<CompassEvent>(
                        stream: FlutterCompass.events,
                        builder: (ctx, snap) {
                          final heading = snap.data?.heading ?? 0.0;
                          final angleRad = (qiblaAngle - heading) * (math.pi / 180.0);
                          return SizedBox(
                            width: 190,
                            height: 190,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                Container(
                                  width: 186,
                                  height: 186,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(color: cs.primary.withValues(alpha: 0.3), width: 3),
                                    color: cs.primary.withValues(alpha: 0.05),
                                  ),
                                ),
                                Transform.rotate(
                                  angle: angleRad,
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.navigation_rounded, size: 64, color: SakeenahTheme.gold),
                                      Text('الكعبة', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: cs.primary)),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'ضع الهاتف أفقياً بعيداً عن المعادن لدقة البوصلة.',
                        style: TextStyle(fontSize: 11.5, color: cs.onSurface.withValues(alpha: 0.55)),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Hijri Calendar & Occasions
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('التقويم الهجري والمناسبات',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: cs.primary)),
                      const SizedBox(height: 8),
                      Text(
                        '${hijri.hDay} ${hijri.longMonthName} ${hijri.hYear} هـ',
                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                      ),
                      if (badges.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: badges
                              .map((b) => Chip(
                                    avatar: const Icon(Icons.star_rounded, size: 16, color: SakeenahTheme.gold),
                                    label: Text(b, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                                  ))
                              .toList(),
                        ),
                      ],
                      const Divider(height: 22),
                      const Text('مواسم الطاعات:', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                      const SizedBox(height: 6),
                      const Text(
                        '• الأيام البيض: 13، 14، 15 من كل شهر هجري.\n'
                        '• صيام التطوع: الاثنين والخميس، ويوم عرفة، وعاشوراء.\n'
                        '• رمضان: يبدأ الإمساك قبل الفجر، والإفطار عند أذان المغرب.',
                        style: TextStyle(fontSize: 13, height: 1.7),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Qiyam al-Layl & Witr
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('قيام الليل والوتر — ${city.name}',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: cs.primary)),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: _timeBox('منتصف الليل الشرعي', _fmtTime(sunnah.middleOfTheNight), cs),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _timeBox('الثلث الأخير من الليل', _fmtTime(sunnah.lastThirdOfTheNight), cs),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        '«ينزل ربنا تبارك وتعالى كل ليلة إلى السماء الدنيا حين يبقى ثلث الليل الآخر يقول: من يدعوني فأستجيب له، من يسألني فأعطيه، من يستغفرني فأغفر له» — متفق عليه.',
                        style: TextStyle(fontFamily: 'Naskh', fontSize: 15, height: 1.85, color: cs.onSurface.withValues(alpha: 0.85)),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _timeBox(String label, String value, ColorScheme cs) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cs.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Text(label, style: TextStyle(fontSize: 11.5, color: cs.onSurface.withValues(alpha: 0.7)), textAlign: TextAlign.center),
          const SizedBox(height: 4),
          Text(value, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: cs.primary)),
        ],
      ),
    );
  }
}
