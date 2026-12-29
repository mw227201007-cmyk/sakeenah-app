import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/theme.dart';

class AdhanScreen extends StatefulWidget {
  final String prayerName;
  final String cityName;
  final String muezzinName;
  final String adhanTime;

  const AdhanScreen({
    super.key,
    required this.prayerName,
    required this.cityName,
    this.muezzinName = 'أذان المسجد الحرام',
    required this.adhanTime,
  });

  @override
  State<AdhanScreen> createState() => _AdhanScreenState();
}

class _AdhanScreenState extends State<AdhanScreen> {
  bool _muted = false;

  @override
  Widget build(BuildContext context) {
    return KeyboardListener(
      focusNode: FocusNode()..requestFocus(),
      onKeyEvent: (event) {
        if (event is KeyDownEvent &&
            (event.logicalKey == LogicalKeyboardKey.audioVolumeDown ||
                event.logicalKey == LogicalKeyboardKey.audioVolumeUp)) {
          setState(() => _muted = true);
        }
      },
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
        body: Container(
          width: double.infinity,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF0A332B), Color(0xFF0F5C4D), Color(0xFF07211C)],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Chip(
                        backgroundColor: Colors.white.withValues(alpha: 0.14),
                        side: BorderSide.none,
                        label: Text(widget.cityName, style: const TextStyle(color: Colors.white)),
                        avatar: const Icon(Icons.location_on_rounded, color: SakeenahTheme.goldLight, size: 16),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded, color: Colors.white, size: 28),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                  Column(
                    children: [
                      Container(
                        width: 110,
                        height: 110,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withValues(alpha: 0.1),
                          border: Border.all(color: SakeenahTheme.goldLight, width: 2.5),
                        ),
                        child: const Icon(Icons.mosque_rounded, size: 54, color: SakeenahTheme.goldLight),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        'حان الآن وقت صلاة ${widget.prayerName}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        widget.adhanTime,
                        style: const TextStyle(
                          color: SakeenahTheme.goldLight,
                          fontSize: 42,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'المؤذن: ${widget.muezzinName}',
                        style: const TextStyle(color: Colors.white70, fontSize: 15),
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        '«حَيَّ عَلَى الصَّلَاةِ • حَيَّ عَلَى الْفَلَاحِ»',
                        style: TextStyle(fontFamily: 'Naskh', color: Colors.white, fontSize: 20),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: const BorderSide(color: Colors.white54),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          icon: Icon(_muted ? Icons.volume_off_rounded : Icons.volume_up_rounded),
                          label: Text(_muted ? 'تم كتم الصوت' : 'إيقاف الصوت'),
                          onPressed: () => setState(() => _muted = !_muted),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: SakeenahTheme.gold,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          icon: const Icon(Icons.check_rounded),
                          label: const Text('إغلاق'),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
    );
  }
}
