import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/theme.dart';
import '../services/notification_service.dart';
import '../services/prayer_service.dart';

class RemindersScreen extends StatefulWidget {
  final CityLocation city;
  const RemindersScreen({super.key, required this.city});

  @override
  State<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends State<RemindersScreen> {
  bool _adhanEnabled = true;
  bool _qiyamEnabled = true;
  bool _salawatEnabled = true;
  bool _morningAdhkar = true;
  bool _eveningAdhkar = true;
  bool _quranWird = false;
  int _salawatIntervalMin = 60;
  int _preAdhanMin = 15;
  final Map<String, bool> _prayerMute = {
    'fajr': false,
    'dhuhr': false,
    'asr': false,
    'maghrib': false,
    'isha': false,
  };

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _adhanEnabled = p.getBool('rem_adhan') ?? true;
      _qiyamEnabled = p.getBool('rem_qiyam') ?? true;
      _salawatEnabled = p.getBool('rem_salawat') ?? true;
      _morningAdhkar = p.getBool('rem_morning') ?? true;
      _eveningAdhkar = p.getBool('rem_evening') ?? true;
      _quranWird = p.getBool('rem_quran') ?? false;
      _salawatIntervalMin = p.getInt('rem_salawat_min') ?? 60;
      _preAdhanMin = p.getInt('rem_pre_adhan_min') ?? 15;
      for (final k in _prayerMute.keys) {
        _prayerMute[k] = p.getBool('mute_$k') ?? false;
      }
    });
  }

  Future<void> _saveAndSchedule() async {
    final p = await SharedPreferences.getInstance();
    await p.setBool('rem_adhan', _adhanEnabled);
    await p.setBool('rem_qiyam', _qiyamEnabled);
    await p.setBool('rem_salawat', _salawatEnabled);
    await p.setBool('rem_morning', _morningAdhkar);
    await p.setBool('rem_evening', _eveningAdhkar);
    await p.setBool('rem_quran', _quranWird);
    await p.setInt('rem_salawat_min', _salawatIntervalMin);
    await p.setInt('rem_pre_adhan_min', _preAdhanMin);
    for (final e in _prayerMute.entries) {
      await p.setBool('mute_${e.key}', e.value);
    }
    await NotificationService.instance.requestPermissions();
    await NotificationService.instance.schedulePrayerNotifications(
      city: widget.city,
      adhanEnabled: _adhanEnabled,
      qiyamEnabled: _qiyamEnabled,
      salawatEnabled: _salawatEnabled,
    );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم حفظ وجدولة التنبيهات بنجاح')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('إدارة التنبيهات والتذكيرات'),
          actions: [
            TextButton.icon(
              icon: const Icon(Icons.check_rounded),
              label: const Text('حفظ'),
              onPressed: _saveAndSchedule,
            ),
          ],
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
            children: [
              Card(
                child: Column(
                  children: [
                    SwitchListTile(
                      title: const Text('تنبيهات الصلوات الخمس والأذان', style: TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text('المدينة: ${widget.city.name} • تنبيه قبل الصلاة بـ $_preAdhanMin دقيقة'),
                      value: _adhanEnabled,
                      onChanged: (v) => setState(() => _adhanEnabled = v),
                    ),
                    if (_adhanEnabled) ...[
                      const Divider(height: 1),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        child: Wrap(
                          spacing: 8,
                          children: [
                            for (final entry in const {
                              'fajr': 'الفجر',
                              'dhuhr': 'الظهر',
                              'asr': 'العصر',
                              'maghrib': 'المغرب',
                              'isha': 'العشاء',
                            }.entries)
                              FilterChip(
                                label: Text('${entry.value}${_prayerMute[entry.key]! ? ' (مكتوم)' : ''}'),
                                selected: !_prayerMute[entry.key]!,
                                onSelected: (on) => setState(() => _prayerMute[entry.key] = !on),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Card(
                child: Column(
                  children: [
                    SwitchListTile(
                      title: const Text('تذكير الصلاة على النبي ﷺ', style: TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text('كل $_salawatIntervalMin دقيقة'),
                      secondary: const Icon(Icons.favorite_rounded, color: SakeenahTheme.gold),
                      value: _salawatEnabled,
                      onChanged: (v) => setState(() => _salawatEnabled = v),
                    ),
                    if (_salawatEnabled)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                        child: Wrap(
                          spacing: 8,
                          children: [5, 10, 15, 30, 60].map((m) {
                            final sel = _salawatIntervalMin == m;
                            return ChoiceChip(
                              selected: sel,
                              label: Text('$m د'),
                              selectedColor: cs.primary,
                              labelStyle: TextStyle(color: sel ? cs.onPrimary : cs.onSurface),
                              showCheckmark: false,
                              onSelected: (_) => setState(() => _salawatIntervalMin = m),
                            );
                          }).toList(),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Card(
                child: Column(
                  children: [
                    SwitchListTile(
                      title: const Text('أذكار الصباح', style: TextStyle(fontWeight: FontWeight.w600)),
                      value: _morningAdhkar,
                      onChanged: (v) => setState(() => _morningAdhkar = v),
                    ),
                    const Divider(height: 1),
                    SwitchListTile(
                      title: const Text('أذكار المساء', style: TextStyle(fontWeight: FontWeight.w600)),
                      value: _eveningAdhkar,
                      onChanged: (v) => setState(() => _eveningAdhkar = v),
                    ),
                    const Divider(height: 1),
                    SwitchListTile(
                      title: const Text('قيام الليل والوتر (الثلث الأخير)', style: TextStyle(fontWeight: FontWeight.w600)),
                      value: _qiyamEnabled,
                      onChanged: (v) => setState(() => _qiyamEnabled = v),
                    ),
                    const Divider(height: 1),
                    SwitchListTile(
                      title: const Text('تذكير الورد القرآني اليومي', style: TextStyle(fontWeight: FontWeight.w600)),
                      value: _quranWird,
                      onChanged: (v) => setState(() => _quranWird = v),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                icon: const Icon(Icons.notifications_active_rounded),
                label: const Text('تجربة إشعار فوري الآن'),
                onPressed: () async {
                  await NotificationService.instance.requestPermissions();
                  await NotificationService.instance.showInstant(
                    id: 999,
                    title: 'تذكير من تطبيق سكينة',
                    body: 'اللهم صلِّ وسلّم على نبينا محمد ﷺ',
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
