import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:typed_data';
import 'package:firebase_auth/firebase_auth.dart';

class KenanganScreen extends StatefulWidget {
  const KenanganScreen({Key? key}) : super(key: key);

  @override
  State<KenanganScreen> createState() => _KenanganScreenState();
}

class _KenanganScreenState extends State<KenanganScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _judulController = TextEditingController();
  final TextEditingController _deskripsiController = TextEditingController();

  Uint8List? _imageBytes;
  String? _imageName;
  String? _errorMessage;
  String _debugMsg = '';

  final List<String> options = ['Pribadi', 'Keluarga', 'Teman', 'Liburan', 'Lainnya'];
  String? selectedOption;

  @override
  void initState() {
    super.initState();
    selectedOption = options[0];
  }

  Future<void> _pickImage() async {
    try {
      final picker = ImagePicker();
      final XFile? image = await picker.pickImage(source: ImageSource.gallery);
      if (image != null) {
        final bytes = await image.readAsBytes();
        setState(() {
          _imageBytes = bytes;
          _imageName = image.name;
          _errorMessage = null;
        });
      }
    } catch (e) {
      setState(() => _errorMessage = 'Gagal memilih gambar: $e');
    }
  }

  Future<String> _uploadToCloudinary(Uint8List imageBytes) async {
    _addDebug('Starting Cloudinary upload');

    final url = Uri.parse('https://api.cloudinary.com/v1_1/dhtevvruf/upload');
    final request = http.MultipartRequest('POST', url)
      ..fields['upload_preset'] = 'xzxyhatj'
      ..files.add(
        http.MultipartFile.fromBytes(
          'file',
          imageBytes,
          filename: _imageName ?? 'gambar_${DateTime.now().millisecondsSinceEpoch}.jpg',
        ),
      );

    final response = await http.Response.fromStream(await request.send());

    if (response.statusCode != 200) {
      throw Exception('Upload gagal: ${response.body}');
    }

    final jsonData = json.decode(response.body);
    final imageUrl = jsonData['secure_url'];

    if (imageUrl == null || imageUrl.isEmpty) {
      throw Exception('Gagal dapatkan URL gambar');
    }

    _addDebug('✅ Cloudinary upload success:\n$imageUrl');
    return imageUrl;
  }

  void _addDebug(String msg) {
    print(msg); // Keep logging in console for debugging
    if (!mounted) return;
    setState(() => _debugMsg = msg);
  }

  Future<void> _saveKenangan() async {
    if (!_formKey.currentState!.validate()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Harap isi semua field')),
      );
      return;
    }

    if (_imageBytes == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Harap pilih gambar')),
      );
      return;
    }

    try {
      if (_imageBytes == null || _imageBytes!.isEmpty) {
        throw Exception('Data gambar tidak valid');
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sedang menyimpan kenangan...')),
      );

      String? imageUrl;
      try {
        imageUrl = await _uploadToCloudinary(_imageBytes!);
        if (imageUrl.isEmpty) {
          throw Exception('URL gambar kosong');
        }
      } catch (e) {
        throw Exception('Gagal upload gambar: $e');
      }

      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception('User belum login');

      final judul = _judulController.text.trim();
      final deskripsi = _deskripsiController.text.trim();
      
      if (judul.isEmpty || deskripsi.isEmpty || selectedOption == null) {
        throw Exception('Data form tidak lengkap');
      }

      if (imageUrl.isEmpty) {
        throw Exception('URL gambar tidak valid');
      }

      final data = {
        'judul': judul,
        'deskripsi': deskripsi,
        'kategori': selectedOption ?? 'Lainnya',
        'imageUrl': imageUrl,
        'createdAt': FieldValue.serverTimestamp(),
        'userId': user.uid,
        'createdBy': user.email ?? 'anonymous',
        'lastModified': DateTime.now().toIso8601String(),
      };

      final docRef = await FirebaseFirestore.instance
          .collection('kenangan')
          .add(data);
          
      if (docRef.id.isEmpty) {
        throw Exception('Document ID kosong');
      }

      if (!mounted) return;

      // Reset form
      _formKey.currentState?.reset();
      _judulController.clear();
      _deskripsiController.clear();
      setState(() {
        _imageBytes = null;
        _imageName = null;
        selectedOption = options[0];
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Kenangan berhasil disimpan'),
          backgroundColor: Colors.green,
        ),
      );

    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceAll('Exception: ', '')),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  void dispose() {
    _judulController.dispose();
    _deskripsiController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tambah Kenangan')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_debugMsg.isNotEmpty)
                Container(
                  padding: const EdgeInsets.all(8),
                  color: Colors.grey[200],
                  child: Text('Debug: $_debugMsg', style: const TextStyle(fontSize: 10)),
                ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _judulController,
                decoration: const InputDecoration(
                  labelText: 'Judul Kenangan',
                  border: OutlineInputBorder(),
                ),
                validator: (value) => value == null || value.isEmpty ? 'Judul wajib diisi' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _deskripsiController,
                decoration: const InputDecoration(
                  labelText: 'Deskripsi',
                  border: OutlineInputBorder(),
                ),
                maxLines: 3,
                validator: (value) => value == null || value.isEmpty ? 'Deskripsi wajib diisi' : null,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: selectedOption,
                decoration: const InputDecoration(
                  labelText: 'Kategori',
                  border: OutlineInputBorder(),
                ),
                items: options.map((opt) => DropdownMenuItem(value: opt, child: Text(opt))).toList(),
                onChanged: (val) => setState(() => selectedOption = val),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: _pickImage,
                icon: const Icon(Icons.photo_library),
                label: const Text('Pilih Gambar'),
              ),
              if (_imageBytes != null) ...[
                const SizedBox(height: 16),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.memory(_imageBytes!, height: 200, fit: BoxFit.cover),
                ),
              ],
              if (_errorMessage != null) ...[
                const SizedBox(height: 8),
                Text(_errorMessage!, style: const TextStyle(color: Colors.red)),
              ],
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: _saveKenangan,
                icon: const Icon(Icons.save),
                label: const Text('Simpan Kenangan'),
                style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
