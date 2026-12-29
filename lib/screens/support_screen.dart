import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/theme.dart';

class SupportScreen extends StatefulWidget {
  const SupportScreen({super.key});

  @override
  State<SupportScreen> createState() => _SupportScreenState();
}

class _SupportScreenState extends State<SupportScreen> {
  final _subjectCtrl = TextEditingController();
  final _msgCtrl = TextEditingController();
  List<Map<String, dynamic>> _tickets = [];

  @override
  void initState() {
    super.initState();
    _loadTickets();
  }

  @override
  void dispose() {
    _subjectCtrl.dispose();
    _msgCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadTickets() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString('support_tickets');
    if (raw != null && mounted) {
      setState(() {
        _tickets = (json.decode(raw) as List).cast<Map<String, dynamic>>();
      });
    }
  }

  Future<void> _submit() async {
    if (_subjectCtrl.text.trim().isEmpty || _msgCtrl.text.trim().isEmpty) return;
    final id = 'SK-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}';
    final ticket = {
      'id': id,
      'subject': _subjectCtrl.text.trim(),
      'message': _msgCtrl.text.trim(),
      'status': 'جديد (محفوظ محلياً)',
      'date': DateTime.now().toString().substring(0, 16),
    };
    _tickets.insert(0, ticket);
    final p = await SharedPreferences.getInstance();
    await p.setString('support_tickets', json.encode(_tickets));
    _subjectCtrl.clear();
    _msgCtrl.clear();
    if (mounted) {
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تم تسجيل التذكرة رقم $id')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('الدعم الفني والتواصل')),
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
                      Text('إرسال مشكلة أو اقتراح', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: cs.primary)),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _subjectCtrl,
                        decoration: const InputDecoration(hintText: 'عنوان الرسالة...'),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _msgCtrl,
                        maxLines: 4,
                        decoration: const InputDecoration(hintText: 'اكتب تفاصيل المشكلة أو الاقتراح...'),
                      ),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        icon: const Icon(Icons.send_rounded),
                        label: const Text('إرسال التذكرة'),
                        onPressed: _submit,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              const Text('معلومات الإصدار: v1.0.0 (إصدار Android بدون إنترنت)', style: TextStyle(fontSize: 12.5)),
              if (_tickets.isNotEmpty) ...[
                const SizedBox(height: 14),
                const Text('التذاكر السابقة', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                const SizedBox(height: 8),
                ..._tickets.map((t) => Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading: const Icon(Icons.confirmation_number_outlined, color: SakeenahTheme.gold),
                        title: Text('${t['id']} — ${t['subject']}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                        subtitle: Text('${t['status']} • ${t['date']}', style: const TextStyle(fontSize: 12)),
                      ),
                    )),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
