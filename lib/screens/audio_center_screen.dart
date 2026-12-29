import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/theme.dart';

class AudioCenterScreen extends StatefulWidget {
  const AudioCenterScreen({super.key});

  @override
  State<AudioCenterScreen> createState() => _AudioCenterScreenState();
}

class _AudioCenterScreenState extends State<AudioCenterScreen> {
  static const _channel = MethodChannel('com.sakeenah.sakeenah_app/native');
  String _selectedMuezzin = 'makkah';
  String _fajrMuezzin = 'madinah';
  double _volume = 0.85;
  bool _respectSilent = true;
  bool _flipToMute = true;
  bool _volumeKeyToMute = true;

  static const _muezzins = [
    {'id': 'makkah', 'name': 'أذان المسجد الحرام', 'desc': 'الشيخ علي أحمد ملا / نداء الحرم المكي'},
    {'id': 'madinah', 'name': 'أذان المسجد النبوي', 'desc': 'النداء المدني الهادئ'},
    {'id': 'egypt', 'name': 'أذان مصري (الشيخ محمد رفعت)', 'desc': 'التراث المصري الأصيل'},
    {'id': 'short', 'name': 'تنبيه قصير هادئ', 'desc': 'تكبيرة واحدة بدون إطالة'},
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _selectedMuezzin = p.getString('audio_muezzin') ?? 'makkah';
      _fajrMuezzin = p.getString('audio_fajr') ?? 'madinah';
      _volume = p.getDouble('audio_volume') ?? 0.85;
      _respectSilent = p.getBool('audio_respect_silent') ?? true;
      _flipToMute = p.getBool('audio_flip_mute') ?? true;
      _volumeKeyToMute = p.getBool('audio_vol_mute') ?? true;
    });
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('audio_muezzin', _selectedMuezzin);
    await p.setString('audio_fajr', _fajrMuezzin);
    await p.setDouble('audio_volume', _volume);
    await p.setBool('audio_respect_silent', _respectSilent);
    await p.setBool('audio_flip_mute', _flipToMute);
    await p.setBool('audio_vol_mute', _volumeKeyToMute);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم حفظ إعدادات الصوتيات والمؤذنين')),
      );
    }
  }

  Future<void> _previewSound(String label, String spokenText) async {
    try {
      final spoke = await _channel.invokeMethod<bool>('speakArabic', {'text': spokenText}) ?? false;
      if (!spoke) {
        await _channel.invokeMethod('playPreviewTone');
      }
    } catch (_) {}
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('معاينة: $label'), duration: const Duration(milliseconds: 1200)),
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
          title: const Text('مركز الصوتيات والمؤذنين'),
          actions: [
            TextButton.icon(
              icon: const Icon(Icons.check_rounded),
              label: const Text('حفظ'),
              onPressed: _save,
            ),
          ],
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.volume_up_rounded, color: SakeenahTheme.gold),
                          const SizedBox(width: 8),
                          const Text('مستوى صوت التنبيهات', style: TextStyle(fontWeight: FontWeight.w700)),
                          const Spacer(),
                          Text('${(_volume * 100).round()}%'),
                        ],
                      ),
                      Slider(
                        value: _volume,
                        min: 0.1,
                        max: 1.0,
                        onChanged: (v) => setState(() => _volume = v),
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('احترام وضع الصامت وعدم الإزعاج'),
                        value: _respectSilent,
                        onChanged: (v) => setState(() => _respectSilent = v),
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('قلب الهاتف لكتم الأذان والأذكار'),
                        subtitle: const Text('يكتم صوت الأذان أو الذكر فقط عند قلب الهاتف لأسفل'),
                        value: _flipToMute,
                        onChanged: (v) => setState(() => _flipToMute = v),
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('زر الصوت لكتم الأذان والأذكار والصلاة على النبي ﷺ'),
                        subtitle: const Text('الضغط على زر خفض/رفع الصوت يكتم التنبيه فوراً'),
                        value: _volumeKeyToMute,
                        onChanged: (v) => setState(() => _volumeKeyToMute = v),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text('صوت الأذان العام (اضغط ▶ للمعاينة)', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5, color: cs.primary)),
              const SizedBox(height: 8),
              ..._muezzins.map((m) {
                final sel = _selectedMuezzin == m['id'];
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: Icon(
                      sel ? Icons.radio_button_checked : Icons.radio_button_off,
                      color: sel ? cs.primary : cs.onSurface.withValues(alpha: 0.5),
                    ),
                    title: Text(m['name']!, style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(m['desc']!, style: const TextStyle(fontSize: 12)),
                    trailing: IconButton(
                      tooltip: 'معاينة الصوت',
                      icon: Icon(Icons.play_circle_outline_rounded, color: cs.primary),
                      onPressed: () => _previewSound(
                        m['name']!,
                        'الله أكبر الله أكبر، أشهد أن لا إله إلا الله، أشهد أن محمداً رسول الله',
                      ),
                    ),
                    onTap: () => setState(() => _selectedMuezzin = m['id']!),
                  ),
                );
              }),
              const SizedBox(height: 14),
              Text('معاينة أصوات الأذكار والصلاة على النبي ﷺ', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5, color: cs.primary)),
              const SizedBox(height: 8),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      title: const Text('صوت تنبيه الأذكار'),
                      trailing: IconButton(
                        icon: Icon(Icons.play_circle_outline_rounded, color: cs.primary),
                        onPressed: () => _previewSound('تنبيه الأذكار', 'سبحان الله وبحمده، سبحان الله العظيم'),
                      ),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      title: const Text('صوت تذكير الصلاة على النبي ﷺ'),
                      trailing: IconButton(
                        icon: Icon(Icons.play_circle_outline_rounded, color: cs.primary),
                        onPressed: () => _previewSound('تذكير الصلاة على النبي ﷺ', 'اللهم صل وسلم على نبينا محمد'),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Text('صوت أذان الفجر المخصص', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5, color: cs.primary)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: _muezzins.map((m) {
                  final sel = _fajrMuezzin == m['id'];
                  return ChoiceChip(
                    selected: sel,
                    label: Text(m['name']!),
                    selectedColor: cs.primary,
                    labelStyle: TextStyle(fontSize: 12.5, color: sel ? cs.onPrimary : cs.onSurface),
                    showCheckmark: false,
                    onSelected: (_) => setState(() => _fajrMuezzin = m['id']!),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
