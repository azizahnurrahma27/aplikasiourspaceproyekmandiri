import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:typed_data';
import 'janji.dart';
import 'detailjanji.dart';

class DaftarJanjiScreen extends StatelessWidget {
  final ImagePicker _picker = ImagePicker();

  Future<String> _uploadToCloudinary(
      Uint8List imageBytes, String fileName) async {
    final url = Uri.parse('https://api.cloudinary.com/v1_1/dhtevvruf/upload');
    final request = http.MultipartRequest('POST', url)
      ..fields['upload_preset'] = 'xzxyhatj'
      ..files.add(
        http.MultipartFile.fromBytes(
          'file',
          imageBytes,
          filename: fileName,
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

    return imageUrl;
  }

  Future<void> _uploadProofAndUpdateStatus(
      BuildContext context, String docId) async {
    try {
      final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
      if (image == null) return;

      // Show loading dialog
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => Center(child: CircularProgressIndicator()),
      );

      // Read image as bytes
      final imageBytes = await image.readAsBytes();

      // Upload to Cloudinary
      final imageUrl = await _uploadToCloudinary(
        imageBytes,
        'proof_${DateTime.now().millisecondsSinceEpoch}.jpg',
      );

      // Update status and proof URL in Firestore
      await FirebaseFirestore.instance.collection('janji').doc(docId).update({
        'status': 'terpenuhi',
        'proofImage': imageUrl,
        'completedAt': FieldValue.serverTimestamp(),
      });

      Navigator.pop(context); // Close loading dialog
    } catch (e) {
      print('Error: $e');
      Navigator.pop(context); // Close loading dialog
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengupload bukti')),
      );
    }
  }

  String? _getPublicIdFromUrl(String? url) {
    if (url == null) return null;
    final uri = Uri.parse(url);
    final pathSegments = uri.pathSegments;
    if (pathSegments.length < 2) return null;

    // Get the filename without extension
    final fileName = pathSegments.last;
    return fileName.substring(0, fileName.lastIndexOf('.'));
  }

  Future<void> _deleteFromCloudinary(String? imageUrl) async {
    if (imageUrl == null) return;

    final publicId = _getPublicIdFromUrl(imageUrl);
    if (publicId == null) return;

    final url = Uri.parse('https://api.cloudinary.com/v1_1/dhtevvruf/destroy');
    try {
      await http.post(
        url,
        body: {
          'public_id': publicId,
          'upload_preset': 'xzxyhatj',
        },
      );
    } catch (e) {
      print('Error deleting from Cloudinary: $e');
    }
  }

  Future<void> _deleteJanji(
      BuildContext context, String docId, String title) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Hapus Janji'),
        content: Text('Apakah Anda yakin ingin menghapus janji "$title"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Batal'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirm ?? false) {
      try {
        // Get the document data first to get the image URL
        final doc = await FirebaseFirestore.instance
            .collection('janji')
            .doc(docId)
            .get();

        final data = doc.data();
        final imageUrl = data?['proofImage'] as String?;

        // Delete from Firestore
        await FirebaseFirestore.instance
            .collection('janji')
            .doc(docId)
            .delete();

        // Delete from Cloudinary if image exists
        if (imageUrl != null) {
          await _deleteFromCloudinary(imageUrl);
        }

        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Janji berhasil dihapus'),
            backgroundColor: Colors.green,
          ),
        );
      } catch (e) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal menghapus janji: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Daftar Janji'),
        actions: [
          IconButton(
            icon: Icon(Icons.add),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => JanjiScreen()),
              );
            },
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('janji')
            .where('userId', isEqualTo: FirebaseAuth.instance.currentUser?.uid)
            // Temporarily remove orderBy until index is ready
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator());
          }

          final docs = snapshot.data?.docs ?? [];

          if (docs.isEmpty) {
            return Center(child: Text('Belum ada janji'));
          }

          return ListView.builder(
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final data = docs[index].data() as Map<String, dynamic>;
              final date = data['date'] != null
                  ? (data['date'] as Timestamp).toDate()
                  : DateTime.now();

              return Card(
                elevation: 4,
                margin: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              data['title'] ?? '',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          PopupMenuButton(
                            icon: Icon(Icons.more_vert),
                            itemBuilder: (context) => [
                              PopupMenuItem(
                                value: 'delete',
                                child: Row(
                                  children: [
                                    Icon(Icons.delete,
                                        color: Colors.red, size: 20),
                                    SizedBox(width: 8),
                                    Text('Hapus',
                                        style: TextStyle(color: Colors.red)),
                                  ],
                                ),
                              ),
                            ],
                            onSelected: (value) {
                              if (value == 'delete') {
                                _deleteJanji(context, docs[index].id,
                                    data['title'] ?? '');
                              }
                            },
                          ),
                        ],
                      ),
                      SizedBox(height: 8),
                      Text(
                        data['description'] ?? '',
                        style: TextStyle(fontSize: 16),
                      ),
                      SizedBox(height: 12),
                      Row(
                        children: [
                          Icon(Icons.calendar_today, size: 16),
                          SizedBox(width: 4),
                          Text(
                            data['date'] != null
                                ? '${date.day}/${date.month}/${date.year}'
                                : 'Tanggal tidak tersedia',
                            style: TextStyle(fontSize: 14),
                          ),
                          SizedBox(width: 16),
                          Icon(Icons.access_time, size: 16),
                          SizedBox(width: 4),
                          Text(
                            data['date'] != null
                                ? '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}'
                                : 'Waktu tidak tersedia',
                            style: TextStyle(fontSize: 14),
                          ),
                        ],
                      ),
                      Divider(height: 24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Chip(
                            label: Text(
                              data['status'] ?? '',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            backgroundColor: data['status'] == 'belum terpenuhi'
                                ? Colors.orange
                                : Colors.green,
                          ),
                          if (data['status'] == 'belum terpenuhi')
                            ElevatedButton.icon(
                              onPressed: () => _uploadProofAndUpdateStatus(
                                  context, docs[index].id),
                              icon: Icon(Icons.upload_file),
                              label: Text('Upload Bukti'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.green,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(20),
                                ),
                              ),
                            ),
                        ],
                      ),
                      if (data['proofImage'] != null)
                        Container(
                          margin: EdgeInsets.only(top: 12),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.grey.shade300),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: EdgeInsets.all(8),
                                child: Text(
                                  'Bukti Terpenuhi:',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.green,
                                  ),
                                ),
                              ),
                              ClipRRect(
                                borderRadius: BorderRadius.vertical(
                                    bottom: Radius.circular(12)),
                                child: Image.network(
                                  data['proofImage'],
                                  height: 160,
                                  width: double.infinity,
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ],
                          ),
                        ),
                      SizedBox(height: 12),
                      Center(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => DetailJanjiScreen(
                                  janjiId: docs[index].id,
                                ),
                              ),
                            );
                          },
                          icon: Icon(Icons.visibility),
                          label: Text('Lihat Detail'),
                          style: OutlinedButton.styleFrom(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
