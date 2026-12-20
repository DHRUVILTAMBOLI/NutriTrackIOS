import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/ai_service.dart';
import '../services/firestore_service.dart';
import '../theme/app_theme.dart';
import 'confirm_meal_screen.dart';

class AddMealScreen extends StatefulWidget {
  final FirestoreService svc;
  final String today;
  const AddMealScreen({super.key, required this.svc, required this.today});
  @override
  State<AddMealScreen> createState() => _AddMealScreenState();
}

class _AddMealScreenState extends State<AddMealScreen> {
  File? _image;
  bool _loading = false;
  final _picker = ImagePicker();

  Future<void> _pick(ImageSource source) async {
    final x = await _picker.pickImage(source: source, imageQuality: 85, maxWidth: 1600);
    if (x == null) return;
    setState(() => _image = File(x.path));
  }

  Future<void> _analyze() async {
    if (_image == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Pick a photo first')));
      return;
    }
    setState(() => _loading = true);
    try {
      final bytes = await _image!.readAsBytes();
      final res = await AiService.analyzeFoodImage(bytes);
      if (!mounted) return;
      if (res == null) throw Exception('Could not analyze food');
      Navigator.of(context).pushReplacement(MaterialPageRoute(
        builder: (_) => ConfirmMealScreen(svc: widget.svc, today: widget.today, initial: res, imagePath: _image!.path),
      ));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Scan failed: $e')));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _manual() {
    Navigator.of(context).pushReplacement(MaterialPageRoute(
      builder: (_) => ConfirmMealScreen(svc: widget.svc, today: widget.today, initial: const {}, imagePath: null),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Add Meal')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('AI Food Scan', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                const Text('Take a photo or pick from gallery. AI will estimate macros.', style: TextStyle(color: AppColors.textSecondary)),
                const SizedBox(height: 14),
                if (_image != null)
                  ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.file(_image!, height: 220, width: double.infinity, fit: BoxFit.cover))
                else
                  Container(
                    height: 180,
                    decoration: BoxDecoration(color: AppColors.cardDarker, borderRadius: BorderRadius.circular(12)),
                    child: const Center(child: Icon(Icons.camera_alt_outlined, size: 48, color: AppColors.textSecondary)),
                  ),
                const SizedBox(height: 14),
                Row(children: [
                  Expanded(child: OutlinedButton.icon(onPressed: () => _pick(ImageSource.camera), icon: const Icon(Icons.photo_camera), label: const Text('Camera'))),
                  const SizedBox(width: 10),
                  Expanded(child: OutlinedButton.icon(onPressed: () => _pick(ImageSource.gallery), icon: const Icon(Icons.photo_library_outlined), label: const Text('Gallery'))),
                ]),
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  onPressed: _loading ? null : _analyze,
                  icon: _loading ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.auto_awesome),
                  label: Text(_loading ? 'Analyzing...' : 'Analyze with AI'),
                ),
              ]),
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: ListTile(
              leading: const Icon(Icons.edit_note, color: AppColors.accentGreen),
              title: const Text('Enter manually'),
              subtitle: const Text('Type food name and macros yourself'),
              trailing: const Icon(Icons.chevron_right),
              onTap: _manual,
            ),
          ),
        ],
      ),
    );
  }
}
