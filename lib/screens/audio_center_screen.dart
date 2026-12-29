import 'package:audioplayers/audioplayers.dart';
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
  final AudioPlayer _player = AudioPlayer();
  String _selectedMuezzin = 'makkah';
  String _fajrMuezzin = 'madinah';
  double _volume = 0.85;
  bool _respectSilent = true;
  bool _flipToMute = true;
  bool _volumeKeyToMute = true;
  String? _customAdhanPath;
  String? _customAdhkarPath;
  String? _customSalawatPath;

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

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<void> _pickCustomAudio(String prefKey, String label) async {
    try {
      final uri = await _channel.invokeMethod<String>('pickAudioFile');
      if (uri != null && uri.isNotEmpty) {
        final p = await SharedPreferences.getInstance();
        await p.setString(prefKey, uri);
        if (mounted) {
          setState(() {
            if (prefKey == 'custom_adhan_uri') _customAdhanPath = uri;
            if (prefKey == 'custom_adhkar_uri') _customAdhkarPath = uri;
            if (prefKey == 'custom_salawat_uri') _customSalawatPath = uri;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('تم اختيار ملف صوتي حقيقي لـ: $label')),
          );
        }
      }
    } catch (_) {}
  }

  Future<void> _previewSound(String label, String spokenText, {String? customUri}) async {
    try {
      await _player.stop();
      await _player.setVolume(_volume);
      if (customUri != null && customUri.isNotEmpty) {
        await _player.play(UrlSource(customUri));
      } else {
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
              Text('إضافة صوتيات مشايخ حقيقية من الهاتف (MP3 / M4A / WAV)', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: cs.primary)),
              const SizedBox(height: 8),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      title: const Text('ملف الأذان الكامل (صوت شيخ حقيقي)'),
                      subtitle: Text(_customAdhanPath == null ? 'لم يتم اختيار ملف بعد' : 'تم اختيار ملف صوتي ✓', style: const TextStyle(fontSize: 12)),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (_customAdhanPath != null)
                            IconButton(
                              icon: Icon(Icons.play_circle_outline_rounded, color: cs.primary),
                              onPressed: () => _previewSound('الأذان الكامل', '', customUri: _customAdhanPath),
                            ),
                          IconButton(
                            icon: const Icon(Icons.folder_open_rounded),
                            onPressed: () => _pickCustomAudio('custom_adhan_uri', 'الأذان الكامل'),
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      title: const Text('ملف الأذكار (صوت شيخ حقيقي)'),
                      subtitle: Text(_customAdhkarPath == null ? 'لم يتم اختيار ملف بعد' : 'تم اختيار ملف صوتي ✓', style: const TextStyle(fontSize: 12)),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (_customAdhkarPath != null)
                            IconButton(
                              icon: Icon(Icons.play_circle_outline_rounded, color: cs.primary),
                              onPressed: () => _previewSound('الأذكار', '', customUri: _customAdhkarPath),
                            ),
                          IconButton(
                            icon: const Icon(Icons.folder_open_rounded),
                            onPressed: () => _pickCustomAudio('custom_adhkar_uri', 'الأذكار'),
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      title: const Text('ملف الصلاة على النبي ﷺ (صوت حقيقي)'),
                      subtitle: Text(_customSalawatPath == null ? 'لم يتم اختيار ملف بعد' : 'تم اختيار ملف صوتي ✓', style: const TextStyle(fontSize: 12)),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (_customSalawatPath != null)
                            IconButton(
                              icon: Icon(Icons.play_circle_outline_rounded, color: cs.primary),
                              onPressed: () => _previewSound('الصلاة على النبي ﷺ', '', customUri: _customSalawatPath),
                            ),
                          IconButton(
                            icon: const Icon(Icons.folder_open_rounded),
                            onPressed: () => _pickCustomAudio('custom_salawat_uri', 'الصلاة على النبي ﷺ'),
                          ),
                        ],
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
