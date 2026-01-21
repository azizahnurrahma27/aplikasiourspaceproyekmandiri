import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../provider/auth_provider.dart' as auth_provider; // Changed this line
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'dart:typed_data';
import 'dart:convert';

class TabunganScreen extends StatefulWidget {
  const TabunganScreen({Key? key}) : super(key: key);

  @override
  _TabunganScreenState createState() => _TabunganScreenState();
}

class _TabunganScreenState extends State<TabunganScreen> {
  final _formKey = GlobalKey<FormState>();
  String _jenis = 'Pemasukan';
  final _jumlahController = TextEditingController();
  final _catatanController = TextEditingController();
  DateTime _selectedDate = DateTime.now();
  bool _isLoading = false;
  String _selectedFilter = 'Semua';
  DateTime? _startDate;
  DateTime? _endDate;
  Uint8List? _imageBytes;
  String? _imageName;
  final _targetController = TextEditingController();
  String? _selectedUserId;

  void _showTargetDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return StreamBuilder<DocumentSnapshot>(
            stream: FirebaseFirestore.instance
                .collection('users')
                .doc('shared_savings') // Use shared document
                .snapshots(),
            builder: (context, userSnapshot) {
              // Fix boolean condition and null safety
              final Map<String, dynamic>? userData =
                  userSnapshot.hasData && userSnapshot.data!.exists
                      ? userSnapshot.data!.data() as Map<String, dynamic>
                      : null;
              final currentTarget = userData?['targetTabungan'] ?? 0;

              return StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('transactions')
                      .snapshots(), // Get all transactions
                  builder: (context, transactionSnapshot) {
                    if (!userSnapshot.hasData || !transactionSnapshot.hasData) {
                      return Center(child: CircularProgressIndicator());
                    }

                    double totalPemasukan = 0;
                    double totalPengeluaran = 0;

                    for (var doc in transactionSnapshot.data!.docs) {
                      final data = doc.data() as Map<String, dynamic>;
                      if (data['jenis'] == 'Pemasukan') {
                        totalPemasukan += (data['jumlah'] ?? 0).toDouble();
                      } else {
                        totalPengeluaran += (data['jumlah'] ?? 0).toDouble();
                      }
                    }

                    final totalTabungan = totalPemasukan - totalPengeluaran;

                    if (currentTarget > 0 && totalTabungan < currentTarget) {
                      return AlertDialog(
                        title: Text('Target Tabungan'),
                        content: Text(
                            'Target tabungan sudah diset dan belum tercapai. Tidak dapat diubah sampai target terpenuhi.'),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: Text('Tutup'),
                          ),
                        ],
                      );
                    }

                    return AlertDialog(
                      title: Text('Set Target Tabungan Bersama'),
                      content: TextFormField(
                        controller: _targetController,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: 'Target Bersama (Rp)',
                          border: OutlineInputBorder(),
                          prefixText: 'Rp ',
                        ),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: Text('Batal'),
                        ),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Color(0xFFFF6B88),
                          ),
                          onPressed: () async {
                            final amount = int.tryParse(_targetController.text
                                    .replaceAll(RegExp(r'[^0-9]'), '')) ??
                                0;

                            await FirebaseFirestore.instance
                                .collection('users')
                                .doc('shared_savings')
                                .set({
                              'targetTabungan': amount,
                            }, SetOptions(merge: true));

                            if (mounted) {
                              Navigator.pop(context);
                              ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                                  content: Text(
                                      'Target tabungan bersama berhasil diset')));
                            }
                          },
                          child: Text('Simpan'),
                        ),
                      ],
                    );
                  });
            });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Tabungan'),
        backgroundColor: Color(0xFFFF6B88),
        elevation: 0,
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFFE4E8), Color(0xFFFFF0F2)],
          ),
        ),
        child: DefaultTabController(
          length: 2,
          child: NestedScrollView(
            headerSliverBuilder: (context, innerBoxIsScrolled) => [
              SliverToBoxAdapter(
                child: Column(
                  children: [
                    _buildSummaryCard(),
                    _buildFilterSection(),
                    _buildTabBar(),
                  ],
                ),
              ),
            ],
            body: TabBarView(
              children: [
                _buildTransactionList(),
                _buildInputForm(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryCard() {
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc('shared_savings')
          .snapshots(),
      builder: (context, userSnapshot) {
        // Fix boolean condition and null safety
        final Map<String, dynamic>? userData =
            userSnapshot.hasData && userSnapshot.data!.exists
                ? userSnapshot.data!.data() as Map<String, dynamic>
                : null;
        final targetTabungan = userData?['targetTabungan'] ?? 0;

        return StreamBuilder<QuerySnapshot>(
          stream:
              FirebaseFirestore.instance.collection('transactions').snapshots(),
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return Center(child: CircularProgressIndicator());
            }

            double totalPemasukan = 0;
            double totalPengeluaran = 0;

            for (var doc in snapshot.data!.docs) {
              final data = doc.data() as Map<String, dynamic>;
              if (data['jenis'] == 'Pemasukan') {
                totalPemasukan += (data['jumlah'] ?? 0).toDouble();
              } else {
                totalPengeluaran += (data['jumlah'] ?? 0).toDouble();
              }
            }

            return Container(
              margin: EdgeInsets.all(16),
              padding: EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.pink.withOpacity(0.1),
                    spreadRadius: 2,
                    blurRadius: 8,
                  ),
                ],
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Target: Rp ${NumberFormat('#,###').format(targetTabungan)}',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      IconButton(
                        icon: Icon(Icons.edit, color: Color(0xFFFF6B88)),
                        onPressed: _showTargetDialog,
                      ),
                    ],
                  ),
                  if (targetTabungan > 0) ...[
                    LinearProgressIndicator(
                      value:
                          ((totalPemasukan - totalPengeluaran) / targetTabungan)
                              .clamp(0, 1),
                      backgroundColor: Colors.grey[200],
                      valueColor:
                          AlwaysStoppedAnimation<Color>(Color(0xFFFF6B88)),
                    ),
                    SizedBox(height: 16),
                  ],
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildSummaryItem(
                          'Total Pemasukan',
                          'Rp ${totalPemasukan.toStringAsFixed(0)}',
                          Colors.green),
                      _buildSummaryItem(
                          'Total Pengeluaran',
                          'Rp ${totalPengeluaran.toStringAsFixed(0)}',
                          Colors.red),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildSummaryItem(String title, String amount, Color color) {
    return Column(
      children: [
        Text(
          title,
          style: TextStyle(
            color: Colors.grey[600],
            fontSize: 14,
          ),
        ),
        SizedBox(height: 8),
        Text(
          amount,
          style: TextStyle(
            color: color,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildTabBar() {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(25),
      ),
      child: TabBar(
        indicator: BoxDecoration(
          borderRadius: BorderRadius.circular(25),
          color: Color(0xFFFF6B88),
        ),
        labelColor: Colors.white,
        unselectedLabelColor: Color(0xFFFF6B88),
        tabs: [
          Tab(text: 'Riwayat Transaksi'),
          Tab(text: 'Tambah Transaksi'),
        ],
      ),
    );
  }

  Widget _buildTransactionList() {
    final auth =
        Provider.of<auth_provider.AuthProvider>(context, listen: false);

    if (!auth.isAuthenticated) {
      return Center(child: Text('Silakan login terlebih dahulu'));
    }

    return StreamBuilder<List<DocumentSnapshot>>(
      stream: _getFilteredTransactions(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          print('Firestore error: ${snapshot.error}');
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.warning_amber_rounded,
                    size: 64, color: Colors.orange),
                SizedBox(height: 16),
                Text(
                  'Database sedang dalam persiapan',
                  style: TextStyle(
                    color: Colors.orange[700],
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 8),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 32),
                  child: Text(
                    'Mohon tunggu beberapa menit, lalu refresh halaman ini',
                    style: TextStyle(color: Colors.grey[600]),
                    textAlign: TextAlign.center,
                  ),
                ),
                SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: () => setState(() {}),
                  icon: Icon(Icons.refresh),
                  label: Text('Refresh'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Color(0xFFFF6B88),
                  ),
                ),
              ],
            ),
          );
        }

        // Add debug print
        print('Querying transactions for user: ${auth.currentUserId}');

        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(child: CircularProgressIndicator());
        }

        final documents = snapshot.data ?? [];

        if (documents.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.account_balance_wallet_outlined,
                  size: 64,
                  color: Colors.grey[400],
                ),
                SizedBox(height: 16),
                Text(
                  'Belum ada transaksi',
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: EdgeInsets.all(16),
          itemCount: documents.length,
          itemBuilder: (context, index) {
            try {
              final doc = documents[index];
              return GestureDetector(
                onTap: () => _showTransactionDetail(doc),
                child: _buildTransactionCard(doc),
              );
            } catch (e) {
              print('Error building transaction card: $e');
              return SizedBox();
            }
          },
        );
      },
    );
  }

  Widget _buildTransactionCard(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    // Validate required fields
    if (!data.containsKey('jenis') || !data.containsKey('jumlah')) {
      print('Invalid document data: ${doc.id}');
      return SizedBox();
    }

    final isIncome = data['jenis'] == 'Pemasukan';
    final amount = data['jumlah']?.toString() ?? '0';
    final note = data['catatan'] ?? 'Tidak ada catatan';
    final timestamp = data['tanggal'] as Timestamp?;
    final date = timestamp?.toDate() ?? DateTime.now();

    return Container(
      margin: EdgeInsets.only(bottom: 12),
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.pink.withOpacity(0.1),
            spreadRadius: 2,
            blurRadius: 8,
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: (isIncome ? Colors.green : Colors.red).withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              isIncome ? Icons.arrow_upward : Icons.arrow_downward,
              color: isIncome ? Colors.green : Colors.red,
            ),
          ),
          SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  note,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Rp $amount',
                  style: TextStyle(
                    color: isIncome ? Colors.green : Colors.red,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  '${date.day}/${date.month}/${date.year}',
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInputForm() {
    return ListView(
      padding: EdgeInsets.all(16),
      children: [
        Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildDropdownField(),
              SizedBox(height: 16),
              _buildAmountField(),
              SizedBox(height: 16),
              _buildDatePicker(),
              SizedBox(height: 16),
              _buildNoteField(),
              SizedBox(height: 16),
              _buildImagePicker(),
              SizedBox(height: 24),
              _buildSubmitButton(),
              SizedBox(height: 40), // Add extra padding at bottom
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDropdownField() {
    return DropdownButtonFormField<String>(
      value: _jenis,
      decoration: InputDecoration(
        labelText: 'Jenis Transaksi',
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
      items: ['Pemasukan', 'Pengeluaran'].map((String value) {
        return DropdownMenuItem<String>(
          value: value,
          child: Text(value),
        );
      }).toList(),
      onChanged: (String? newValue) {
        setState(() {
          _jenis = newValue!;
        });
      },
    );
  }

  Widget _buildAmountField() {
    return TextFormField(
      controller: _jumlahController,
      keyboardType: TextInputType.number,
      decoration: InputDecoration(
        labelText: 'Jumlah (Rp)',
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        prefixText: 'Rp ',
      ),
      validator: (value) {
        if (value == null || value.isEmpty) {
          return 'Jumlah harus diisi';
        }
        return null;
      },
    );
  }

  Widget _buildDatePicker() {
    return GestureDetector(
      onTap: () async {
        final DateTime? picked = await showDatePicker(
          context: context,
          initialDate: _selectedDate,
          firstDate: DateTime(2000),
          lastDate: DateTime(2100),
        );
        if (picked != null) {
          setState(() {
            _selectedDate = picked;
          });
        }
      },
      child: AbsorbPointer(
        child: TextFormField(
          decoration: InputDecoration(
            labelText: 'Tanggal',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            suffixIcon: Icon(Icons.calendar_today),
          ),
          controller: TextEditingController(
            text:
                "${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year}",
          ),
        ),
      ),
    );
  }

  Widget _buildNoteField() {
    return TextFormField(
      controller: _catatanController,
      decoration: InputDecoration(
        labelText: 'Catatan',
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
      maxLines: 3,
    );
  }

  Widget _buildSubmitButton() {
    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: Color(0xFFFF6B88),
        padding: EdgeInsets.symmetric(vertical: 15),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      onPressed: _isLoading ? null : _submitForm,
      child: _isLoading
          ? CircularProgressIndicator(color: Colors.white)
          : Text('Simpan Transaksi'),
    );
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      String? imageUrl;
      if (_imageBytes != null) {
        imageUrl = await _uploadToCloudinary(_imageBytes!);
      }

      final auth =
          Provider.of<auth_provider.AuthProvider>(context, listen: false);
      if (!auth.isAuthenticated) {
        throw Exception('Silakan login terlebih dahulu');
      }

      final amount = int.tryParse(
              _jumlahController.text.replaceAll(RegExp(r'[^0-9]'), '')) ??
          0;
      final now = DateTime.now();

      await FirebaseFirestore.instance.collection('transactions').add({
        'jenis': _jenis,
        'jumlah': amount,
        'tanggal': Timestamp.fromDate(_selectedDate),
        'catatan': _catatanController.text.trim(),
        'imageUrl': imageUrl,
        'createdAt': Timestamp.fromDate(now),
        'userId': auth.currentUserId,
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Transaksi berhasil disimpan')),
        );

        _formKey.currentState!.reset();
        setState(() {
          _jumlahController.clear();
          _catatanController.clear();
          _selectedDate = DateTime.now();
          _jenis = 'Pemasukan';
          _imageBytes = null;
          _imageName = null;
        });
      }
    } catch (e) {
      print('Error saving transaction: $e');
      String errorMessage = 'Gagal menyimpan transaksi';

      if (e.toString().contains('login')) {
        errorMessage = 'Silakan login terlebih dahulu';
      } else if (e.toString().contains('permission-denied')) {
        errorMessage = 'Akses ditolak. Silakan login kembali.';
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(errorMessage)),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Widget _buildFilterSection() {
    return Container(
      padding: EdgeInsets.all(16),
      child: Column(
        children: [
          // Add user filter
          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance.collection('users').snapshots(),
            builder: (context, snapshot) {
              if (!snapshot.hasData) return SizedBox();
              
              final users = snapshot.data!.docs
                  .where((doc) => doc.id != 'shared_savings')
                  .map((doc) {
                final data = doc.data() as Map<String, dynamic>;
                return {
                  'id': doc.id,
                  'email': data['email'] ?? 'Email tidak tersedia',
                };
              }).toList();

              return Container(
                margin: EdgeInsets.only(bottom: 8),
                padding: EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.pink.withOpacity(0.1),
                      spreadRadius: 2,
                      blurRadius: 8,
                    ),
                  ],
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _selectedUserId,
                    isExpanded: true,
                    hint: Text('Pilih User'),
                    items: [
                      DropdownMenuItem(
                        value: null,
                        child: Text('Semua User'),
                      ),
                      ...users.map((user) => DropdownMenuItem(
                            value: user['id'] as String,
                            child: Text(user['email'] as String),
                          )),
                    ],
                    onChanged: (value) => setState(() => _selectedUserId = value),
                  ),
                ),
              );
            },
          ),
          Row(
            children: [
              // Existing filter dropdown
              Expanded(
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.pink.withOpacity(0.1),
                        spreadRadius: 2,
                        blurRadius: 8,
                      ),
                    ],
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _selectedFilter,
                      isExpanded: true,
                      items: ['Semua', 'Pemasukan', 'Pengeluaran']
                          .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                          .toList(),
                      onChanged: (value) =>
                          setState(() => _selectedFilter = value!),
                    ),
                  ),
                ),
              ),
              SizedBox(width: 8),
              // Existing date range button
              IconButton(
                icon: Icon(Icons.date_range),
                style: IconButton.styleFrom(
                  backgroundColor: Colors.white,
                  padding: EdgeInsets.all(12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () => _showDateFilter(context),
              ),
            ],
          ),
          // Add user total savings display
          if (_selectedUserId != null)
            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('transactions')
                  .where('userId', isEqualTo: _selectedUserId)
                  .snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return SizedBox();

                double totalPemasukan = 0;
                double totalPengeluaran = 0;

                for (var doc in snapshot.data!.docs) {
                  final data = doc.data() as Map<String, dynamic>;
                  if (data['jenis'] == 'Pemasukan') {
                    totalPemasukan += (data['jumlah'] ?? 0).toDouble();
                  } else {
                    totalPengeluaran += (data['jumlah'] ?? 0).toDouble();
                  }
                }

                final totalTabungan = totalPemasukan - totalPengeluaran;

                return Container(
                  margin: EdgeInsets.only(top: 8),
                  padding: EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.pink.withOpacity(0.1),
                        spreadRadius: 2,
                        blurRadius: 4,
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Text(
                        'Total Tabungan User Ini:',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Rp ${NumberFormat('#,###').format(totalTabungan)}',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFFFF6B88),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  Future<void> _showDateFilter(BuildContext context) async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(primary: Color(0xFFFF6B88)),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        _startDate = picked.start;
        _endDate = picked.end;
      });
    }
  }

  Stream<List<DocumentSnapshot>> _getFilteredTransactions() {
    Query query = FirebaseFirestore.instance.collection('transactions');

    // Add user filter
    if (_selectedUserId != null) {
      query = query.where('userId', isEqualTo: _selectedUserId);
    }

    if (_selectedFilter != 'Semua') {
      query = query.where('jenis', isEqualTo: _selectedFilter);
    }

    return query
        .orderBy('tanggal', descending: true)
        .snapshots()
        .map((snapshot) {
      if (_startDate != null && _endDate != null) {
        return snapshot.docs.where((doc) {
          final data = doc.data() as Map<String, dynamic>;
          final date = (data['tanggal'] as Timestamp).toDate();
          return date.isAfter(_startDate!) &&
              date.isBefore(_endDate!.add(Duration(days: 1)));
        }).toList();
      }
      return snapshot.docs;
    });
  }

  void _showTransactionDetail(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final isIncome = data['jenis'] == 'Pemasukan';
    final formatter = NumberFormat('#,###');
    final imageUrl = data['imageUrl'] as String?;
    final userId = data['userId'] as String?;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        expand: false,
        builder: (context, scrollController) => SingleChildScrollView(
          controller: scrollController,
          child: Container(
            padding: EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Show user info if userId exists
                if (userId != null)
                  FutureBuilder<DocumentSnapshot>(
                    future: FirebaseFirestore.instance
                        .collection('users')
                        .doc(userId)
                        .get(),
                    builder: (context, snapshot) {
                      if (!snapshot.hasData) return SizedBox();
                      
                      final userData = snapshot.data!.data() as Map<String, dynamic>?;
                      final email = userData?['email'] ?? 'Email tidak tersedia';

                      return Container(
                        margin: EdgeInsets.only(bottom: 16),
                        padding: EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.pink.withOpacity(0.1),
                              spreadRadius: 2,
                              blurRadius: 4,
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.account_circle,
                                color: Color(0xFFFF6B88), size: 24),
                            SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                email,
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ListTile(
                  leading: CircleAvatar(
                    backgroundColor:
                        (isIncome ? Colors.green : Colors.red).withOpacity(0.1),
                    child: Icon(
                      isIncome ? Icons.arrow_upward : Icons.arrow_downward,
                      color: isIncome ? Colors.green : Colors.red,
                    ),
                  ),
                  title: Text(data['jenis'],
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(DateFormat('dd MMMM yyyy')
                      .format((data['tanggal'] as Timestamp).toDate())),
                  trailing: Text(
                    'Rp ${formatter.format(data['jumlah'])}',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: isIncome ? Colors.green : Colors.red,
                    ),
                  ),
                ),
                if (data['catatan'] != null &&
                    data['catatan'].toString().isNotEmpty) ...[
                  Divider(),
                  Padding(
                    padding: EdgeInsets.all(16),
                    child: Text(
                      data['catatan'],
                      style: TextStyle(fontSize: 16),
                    ),
                  ),
                ],
                if (imageUrl != null) ...[
                  Divider(),
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      'Bukti Transaksi',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.network(
                      imageUrl,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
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
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memilih gambar: $e')),
      );
    }
  }

  Future<String?> _uploadToCloudinary(Uint8List imageBytes) async {
    try {
      final url = Uri.parse('https://api.cloudinary.com/v1_1/dhtevvruf/upload');
      final request = http.MultipartRequest('POST', url)
        ..fields['upload_preset'] = 'xzxyhatj'
        ..files.add(
          http.MultipartFile.fromBytes(
            'file',
            imageBytes,
            filename: _imageName ??
                'gambar_${DateTime.now().millisecondsSinceEpoch}.jpg',
          ),
        );

      final response = await http.Response.fromStream(await request.send());
      if (response.statusCode != 200) throw Exception('Upload gagal');

      return json.decode(response.body)['secure_url'];
    } catch (e) {
      print('Error uploading image: $e');
      return null;
    }
  }

  Widget _buildImagePicker() {
    return Column(
      children: [
        ElevatedButton.icon(
          onPressed: _pickImage,
          icon: Icon(Icons.photo_library),
          label: Text('Pilih Bukti Transaksi'),
          style: ElevatedButton.styleFrom(
            backgroundColor: Color(0xFFFF6B88),
            padding: EdgeInsets.symmetric(vertical: 15),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
        if (_imageBytes != null) ...[
          SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.memory(
              _imageBytes!,
              height: 200,
              width: double.infinity,
              fit: BoxFit.cover,
            ),
          ),
        ],
      ],
    );
  }
}
