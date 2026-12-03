import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() => runApp(const AIImageStudioApp());

const _bg = Color(0xFF0D0B14);
const _panel = Color(0xFF191525);
const _purple = Color(0xFF9B6DFF);

class AIImageStudioApp extends StatelessWidget {
  const AIImageStudioApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'AI Image Studio',
        theme: ThemeData(
          brightness: Brightness.dark,
          scaffoldBackgroundColor: _bg,
          colorScheme: ColorScheme.fromSeed(seedColor: _purple, brightness: Brightness.dark),
          useMaterial3: true,
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: _panel,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
          ),
        ),
        home: const StudioPage(),
      );
}

class StudioPage extends StatefulWidget {
  const StudioPage({super.key});

  @override
  State<StudioPage> createState() => _StudioPageState();
}

class _StudioPageState extends State<StudioPage> {
  final _picker = ImagePicker();
  final _prompt = TextEditingController();
  final _negative = TextEditingController();
  Uint8List? _source;
  Uint8List? _result;
  bool _busy = false;
  bool _adultMode = false;
  bool _adultConfirmed = false;
  String _engine = 'sdxl';
  double _strength = 0.65;
  double _steps = 25;
  String _server = '';
  String _apiKey = '';
  String _message = 'أضف صورة واكتب وصف التعديل للبدء';

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _server = prefs.getString('server') ?? '';
      _apiKey = prefs.getString('apiKey') ?? '';
    });
  }

  Future<void> _chooseImage() async {
    final file = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 95);
    if (file == null) return;
    final bytes = await file.readAsBytes();
    setState(() {
      _source = bytes;
      _result = null;
      _message = 'الصورة جاهزة للتحويل';
    });
  }

  Future<void> _settings() async {
    final server = TextEditingController(text: _server);
    final key = TextEditingController(text: _apiKey);
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _panel,
        title: const Text('إعدادات الخادم'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: server, decoration: const InputDecoration(labelText: 'عنوان API الأساسي', hintText: 'https://your-secure-server')),
          const SizedBox(height: 12),
          TextField(controller: key, obscureText: true, decoration: const InputDecoration(labelText: 'مفتاح API (اختياري)')),
          const SizedBox(height: 8),
          const Text('الخادم الحالي يجب أن يدعم SDXL عبر المسار /sdapi/v1/img2img. لا تضع مفاتيح خدمات مدفوعة هنا.', style: TextStyle(color: Colors.white60, fontSize: 12)),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('حفظ')),
        ],
      ),
    );
    if (saved == true) {
      final prefs = await SharedPreferences.getInstance();
      _server = server.text.trim().replaceAll(RegExp(r'/+$'), '');
      _apiKey = key.text.trim();
      await prefs.setString('server', _server);
      await prefs.setString('apiKey', _apiKey);
      if (mounted) setState(() {});
    }
    server.dispose();
    key.dispose();
  }

  Future<void> _toggleAdult(bool value) async {
    if (!value) {
      setState(() { _adultMode = false; _adultConfirmed = false; });
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _panel,
        title: const Text('تأكيد العمر والمسؤولية'),
        content: const Text('هذا الوضع للبالغين فقط. أؤكد أن عمري 18 عاماً أو أكثر، وأنني أملك حق استخدام الصور وموافقة الأشخاص الظاهرين فيها. لا يُسمح بصور القاصرين أو الصور الحميمة دون موافقة.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('أؤكد')),
        ],
      ),
    );
    if (confirmed == true && mounted) setState(() { _adultMode = true; _adultConfirmed = true; });
  }

  Future<void> _generate() async {
    if (_source == null) {
      setState(() => _message = 'اختر صورة أولاً');
      return;
    }
    if (_prompt.text.trim().isEmpty) {
      setState(() => _message = 'اكتب وصف التعديل أولاً');
      return;
    }
    if (_server.isEmpty) {
      setState(() => _message = 'أدخل عنوان خادم GPU من الإعدادات أولاً');
      await _settings();
      return;
    }
    if (_adultMode && !_adultConfirmed) return;
    if (_engine != 'sdxl') {
      setState(() => _message = _engine == 'comfyui'
          ? 'ComfyUI قيد التجهيز؛ الخادم الحالي يشغّل SDXL مباشرة.'
          : 'هذا المحرك السحابي لم يُربط بعد ببوابة آمنة. لن نطلب مفتاحك داخل التطبيق.');
      return;
    }

    setState(() { _busy = true; _message = 'جارٍ إرسال الصورة إلى خادم GPU…'; _result = null; });
    try {
      final uri = Uri.parse('$_server/sdapi/v1/img2img');
      final headers = <String, String>{'Content-Type': 'application/json'};
      if (_apiKey.isNotEmpty) headers['X-API-Key'] = _apiKey;
      final payload = {
        'init_images': [base64Encode(_source!)],
        'prompt': _prompt.text.trim(),
        'negative_prompt': _negative.text.trim(),
        'denoising_strength': _strength,
        'steps': _steps.round(),
        'cfg_scale': 7,
        'width': 768,
        'height': 768,
        'batch_size': 1,
        'n_iter': 1,
      };
      final response = await http.post(uri, headers: headers, body: jsonEncode(payload)).timeout(const Duration(minutes: 5));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        final body = response.body;
        throw Exception('HTTP ${response.statusCode}: ${body.substring(0, body.length > 300 ? 300 : body.length)}');
      }
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final images = data['images'] as List<dynamic>?;
      if (images == null || images.isEmpty) throw Exception('لم يُرجع الخادم أي صورة');
      final encoded = images.first.toString().split(',').last;
      if (!mounted) return;
      setState(() { _result = base64Decode(encoded); _message = 'اكتمل التحويل بنجاح'; });
    } catch (e) {
      if (mounted) setState(() => _message = 'تعذر إنشاء الصورة: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _imagePanel(String title, Uint8List? bytes, {VoidCallback? onTap}) => Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          GestureDetector(
            onTap: onTap,
            child: Container(
              height: 210,
              width: double.infinity,
              decoration: BoxDecoration(color: _panel, borderRadius: BorderRadius.circular(18), border: Border.all(color: Colors.white10)),
              child: bytes == null
                  ? const Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.add_photo_alternate_outlined, size: 36, color: Colors.white54), SizedBox(height: 8), Text('اضغط لاختيار صورة', style: TextStyle(color: Colors.white54))])
                  : ClipRRect(borderRadius: BorderRadius.circular(18), child: Image.memory(bytes, fit: BoxFit.contain)),
            ),
          ),
        ]),
      );

  Widget _sectionTitle(String title, String value) => Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [Text(title), Text(value, style: const TextStyle(color: _purple, fontWeight: FontWeight.bold))],
      );

  @override
  void dispose() {
    _prompt.dispose();
    _negative.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('AI Image Studio', style: TextStyle(fontWeight: FontWeight.bold)),
            Text('حوّل صورك بالذكاء الاصطناعي', style: TextStyle(fontSize: 11, color: Colors.white60)),
          ]),
          actions: [IconButton(onPressed: _settings, icon: const Icon(Icons.tune), tooltip: 'إعدادات الخادم')],
        ),
        body: SafeArea(
          child: ListView(padding: const EdgeInsets.all(16), children: [
            Row(children: [
              _imagePanel('الصورة الأصلية', _source, onTap: _chooseImage),
              const SizedBox(width: 12),
              _imagePanel('النتيجة', _result),
            ]),
            const SizedBox(height: 20),
            DropdownButtonFormField<String>(
              value: _engine,
              decoration: const InputDecoration(
                labelText: 'محرك الذكاء الاصطناعي',
                prefixIcon: Icon(Icons.hub_outlined),
              ),
              items: const [
                DropdownMenuItem(value: 'sdxl', child: Text('SDXL — Kaggle (متاح الآن)')),
                DropdownMenuItem(value: 'comfyui', child: Text('ComfyUI — قيد التجهيز')),
                DropdownMenuItem(value: 'gpt', child: Text('GPT Image 2.5 — سحابي مدفوع')),
                DropdownMenuItem(value: 'seedream', child: Text('Seedream 4.5 — سحابي مدفوع')),
              ],
              onChanged: _busy ? null : (value) {
                if (value != null) setState(() => _engine = value);
              },
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _panel,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.white10),
              ),
              child: Text(
                _engine == 'sdxl'
                    ? 'متاح الآن عبر جلسة Kaggle الحالية. الجلسة مؤقتة وقد تتوقف.'
                    : _engine == 'comfyui'
                        ? 'سيتيح مسارات متعددة مثل Inpainting وControlNet بعد إعداد خادم ComfyUI.'
                        : _engine == 'gpt'
                            ? 'خدمة سحابية مدفوعة. يتطلب ربطاً خلفياً آمناً ومراجعة سياسة المزود قبل الاستخدام.'
                            : 'خدمة سحابية مدفوعة. السعر الإرشادي عبر Vercel AI Gateway هو 0.04 دولار للصورة، وقد يختلف حسب المزود والضرائب.',
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
            ),
            const SizedBox(height: 20),
            TextField(controller: _prompt, maxLines: 3, decoration: const InputDecoration(labelText: 'وصف التعديل Prompt', hintText: 'صف كيف تريد أن تصبح الصورة…', alignLabelWithHint: true)),
            const SizedBox(height: 12),
            TextField(controller: _negative, maxLines: 2, decoration: const InputDecoration(labelText: 'Negative Prompt (اختياري)', hintText: 'ما الذي لا تريد ظهوره؟', alignLabelWithHint: true)),
            const SizedBox(height: 18),
            _sectionTitle('قوة التغيير', '${(_strength * 100).round()}%'),
            Slider(value: _strength, min: 0.1, max: 1, onChanged: (v) => setState(() => _strength = v)),
            _sectionTitle('عدد خطوات التوليد', '${_steps.round()}'),
            Slider(value: _steps, min: 10, max: 50, divisions: 8, onChanged: (v) => setState(() => _steps = v)),
            const SizedBox(height: 8),
            SwitchListTile(
              value: _adultMode,
              onChanged: _toggleAdult,
              contentPadding: EdgeInsets.zero,
              title: const Text('وضع البالغين 18+'),
              subtitle: const Text('يتطلب نموذجاً وخادماً يسمحان بهذا المحتوى'),
              secondary: const Icon(Icons.explicit_outlined),
            ),
            const SizedBox(height: 10),
            FilledButton.icon(
              onPressed: _busy ? null : _generate,
              icon: _busy ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.auto_awesome),
              label: Text(_busy ? 'جارٍ الإنشاء…' : 'إنشاء الصورة'),
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54), backgroundColor: _purple, foregroundColor: Colors.white),
            ),
            const SizedBox(height: 14),
            Center(child: Text(_message, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70, fontSize: 12))),
            const SizedBox(height: 18),
            const Text('التطبيق لا يستضيف GPU بنفسه. يجب تشغيل خادم متوافق أثناء الاستخدام؛ خدمات GPU المجانية مؤقتة وقد تتوقف أو تفرض حصصاً.', style: TextStyle(color: Colors.white38, fontSize: 11), textAlign: TextAlign.center),
          ]),
        ),
      );
}
