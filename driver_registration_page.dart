import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class DriverRegistrationPage extends StatefulWidget {
  const DriverRegistrationPage({super.key});

  @override
  State<DriverRegistrationPage> createState() => _DriverRegistrationPageState();
}

class _DriverRegistrationPageState extends State<DriverRegistrationPage> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _nationalId = TextEditingController();
  final _license = TextEditingController();
  final _car = TextEditingController();
  final _color = TextEditingController();
  final _plate = TextEditingController();
  final _picker = ImagePicker();

  final Map<String, XFile?> _documents = {
    'national_id': null,
    'license': null,
    'vehicle_card': null,
    'insurance': null,
  };

  bool _busy = false;
  String? _message;

  @override
  void dispose() {
    for (final c in [_name, _phone, _nationalId, _license, _car, _color, _plate]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _chooseDocument(String key) async {
    final file = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 78,
      maxWidth: 1800,
    );
    if (file != null) setState(() => _documents[key] = file);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_documents.values.any((f) => f == null)) {
      setState(() => _message = 'لطفاً همه مدارک درخواستی را انتخاب کنید.');
      return;
    }
    if (!Supabase.instance.isInitialized) {
      setState(() => _message =
          'اتصال سرور هنوز تنظیم نشده است. راهنمای README را برای تنظیم Supabase ببینید.');
      return;
    }

    setState(() { _busy = true; _message = null; });
    try {
      final client = Supabase.instance.client;
      final user = client.auth.currentUser;
      if (user == null) {
        throw Exception('ابتدا باید ورود با شماره موبایل و تأیید پیامکی پیاده‌سازی و انجام شود.');
      }

      final docPaths = <String, String>{};
      for (final entry in _documents.entries) {
        final file = File(entry.value!.path);
        final path = '${user.id}/${entry.key}_${DateTime.now().millisecondsSinceEpoch}.jpg';
        await client.storage.from('driver-documents').upload(path, file);
        docPaths[entry.key] = path;
      }

      await client.from('driver_profiles').upsert({
        'user_id': user.id,
        'full_name': _name.text.trim(),
        'phone': _phone.text.trim(),
        'national_id': _nationalId.text.trim(),
        'license_number': _license.text.trim(),
        'car_model': _car.text.trim(),
        'car_color': _color.text.trim(),
        'plate_number': _plate.text.trim(),
        'document_paths': docPaths,
        'status': 'pending_review',
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      });

      setState(() => _message = 'اطلاعات ثبت شد و برای بررسی مدیریت ارسال گردید.');
    } catch (e) {
      setState(() => _message = 'ثبت‌نام انجام نشد: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _field(String label, TextEditingController controller,
      {TextInputType type = TextInputType.text, int min = 2}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        keyboardType: type,
        decoration: InputDecoration(labelText: label, prefixIcon: const Icon(Icons.edit_outlined)),
        validator: (v) => (v == null || v.trim().length < min) ? 'لطفاً $label را درست وارد کنید' : null,
      ),
    );
  }

  Widget _documentTile(String key, String title) {
    final selected = _documents[key] != null;
    return Card(
      elevation: 0,
      color: Colors.white,
      child: ListTile(
        leading: Icon(selected ? Icons.check_circle : Icons.upload_file,
            color: selected ? Colors.green : const Color(0xFF087E75)),
        title: Text(title),
        subtitle: Text(selected ? 'فایل انتخاب شده' : 'برای انتخاب تصویر لمس کنید'),
        trailing: const Icon(Icons.chevron_left),
        onTap: () => _chooseDocument(key),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('راهینو | ثبت‌نام راننده', style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        backgroundColor: const Color(0xFF087E75),
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: const Color(0xFFE1F2EF),
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('به خانواده رانندگان راهینو خوش آمدید',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              SizedBox(height: 6),
              Text('اطلاعات و مدارک خود را وارد کنید. حساب شما پس از بررسی مدیریت فعال می‌شود.'),
            ]),
          ),
          const SizedBox(height: 18),
          Form(
            key: _formKey,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const Text('اطلاعات شخصی', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              _field('نام و نام خانوادگی', _name),
              _field('شماره موبایل', _phone, type: TextInputType.phone, min: 10),
              _field('کد ملی', _nationalId, type: TextInputType.number, min: 10),
              _field('شماره گواهینامه', _license),
              const Divider(height: 28),
              const Text('مشخصات خودرو', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              _field('مدل خودرو', _car),
              _field('رنگ خودرو', _color),
              _field('شماره پلاک', _plate),
              const Divider(height: 28),
              const Text('مدارک راننده و خودرو', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              _documentTile('national_id', 'تصویر کارت ملی'),
              _documentTile('license', 'تصویر گواهینامه'),
              _documentTile('vehicle_card', 'تصویر کارت خودرو'),
              _documentTile('insurance', 'تصویر بیمه‌نامه'),
              const SizedBox(height: 16),
              if (_message != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(_message!, style: TextStyle(
                    color: _message!.contains('ثبت شد') ? Colors.green.shade800 : Colors.red.shade700)),
                ),
              FilledButton.icon(
                onPressed: _busy ? null : _submit,
                icon: _busy
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.send),
                label: Text(_busy ? 'در حال ارسال...' : 'ارسال اطلاعات برای بررسی'),
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF087E75),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'توجه: این بسته، کد اولیه پروژه است. ورود پیامکی، تنظیمات سرور و سیاست‌های امنیتی باید پیش از استفاده واقعی تکمیل و آزمایش شوند.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: Colors.black54),
              ),
            ]),
          ),
        ],
      ),
    );
  }
}
