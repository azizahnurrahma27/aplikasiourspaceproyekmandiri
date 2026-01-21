import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart'; // Add this import
import 'package:firebase_database/firebase_database.dart'; // Add this import
import '../provider/auth_provider.dart';
import 'tabungan.dart'; // Add this import
import 'chat.dart'; // Add this import
import 'kenangan.dart'; // Add this import
import 'daftarkenangan.dart'; // Add this import
import 'notifikasi.dart'; // Add this import
import 'janji.dart'; // Add this import
import 'daftar_janji.dart'; // Add this import
import 'profile_screen.dart'; // Add this import

class HomePageScreen extends StatelessWidget {
  const HomePageScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: _buildDrawer(context),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFFFE4E8),
              Color(0xFFFFF0F2),
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              _buildAppBar(),
              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.all(16),
                  child: Column(
                    children: [
                      _buildProfileCard(),
                      SizedBox(height: 20),
                      _buildFeatureGrid(context),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: _buildBottomNavigationBar(),
    );
  }

  Widget _buildDrawer(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final isLoggedIn = auth.isAuthenticated;

    final menuItems = [
      {
        'icon': Icons.savings,
        'title': 'Tabungan',
        'color': Color(0xFFFF90A6),
        'requiresAuth': false
      },
      {
        'icon': Icons.chat,
        'title': 'Chat',
        'color': Color(0xFFFF7993),
        'requiresAuth': true
      },
      {
        'icon': Icons.photo_album,
        'title': 'Kenangan',
        'color': Color(0xFFFF6B88),
        'requiresAuth': false
      },
      {
        'icon': Icons.games,
        'title': 'Game',
        'color': Color(0xFFFF90A6),
        'requiresAuth': false
      },
      {
        'icon': Icons.local_activity,
        'title': 'Aktivitas',
        'color': Color(0xFFFF7993),
        'requiresAuth': false
      },
      {
        'icon': Icons.notifications_active,
        'title': 'Notifikasi',
        'color': Color(0xFFFF6B88),
        'requiresAuth': false
      },
    ];

    return Drawer(
      child: Container(
        color: Colors.white,
        child: Column(
          children: [
            UserAccountsDrawerHeader(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xFFFF6B88),
                    Color(0xFFFF90A6),
                  ],
                ),
              ),
              currentAccountPicture: CircleAvatar(
                backgroundColor: Colors.white,
                child: Icon(Icons.person, color: Color(0xFFFF6B88), size: 50),
              ),
              accountName: Text(auth.currentUser?.displayName ?? 'You'),
              accountEmail: Text(auth.currentUser?.email ?? ''),
            ),
            Expanded(
              child: ListView.builder(
                itemCount: menuItems.length,
                itemBuilder: (context, index) {
                  final item = menuItems[index];
                  final bool isAccessible = !(item['requiresAuth'] as bool) ||
                      isLoggedIn; // Fixed boolean expression

                  if (item['title'] == 'Chat') {
                    FirebaseDatabase.instance.databaseURL =
                        'https://fireflutter-68996-default-rtdb.firebaseio.com';

                    return StreamBuilder<DatabaseEvent>(
                      stream: FirebaseDatabase.instance
                          .ref('chats/global/messages')
                          .orderByChild('read')
                          .equalTo(false)
                          .onValue,
                      builder: (context, snapshot) {
                        int unreadCount = 0;

                        if (snapshot.hasData &&
                            snapshot.data!.snapshot.value != null) {
                          final messages = Map<String, dynamic>.from(
                              snapshot.data!.snapshot.value as Map);

                          // Only count messages sent to current user
                          final currentUserId = auth.currentUserId;
                          unreadCount = messages.values.where((msg) {
                            return msg['senderId'] != currentUserId;
                          }).length;
                        }

                        return ListTile(
                          leading: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Icon(
                                item['icon'] as IconData,
                                color: item['color'] as Color,
                              ),
                              if (unreadCount > 0 && isAccessible)
                                Positioned(
                                  top: -8,
                                  right: -8,
                                  child: Container(
                                    padding: EdgeInsets.symmetric(
                                        horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: Colors.red,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                          color: Colors.white, width: 2),
                                    ),
                                    constraints: BoxConstraints(
                                      minWidth: 20,
                                      minHeight: 20,
                                    ),
                                    child: Text(
                                      unreadCount.toString(),
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          title: Row(
                            children: [
                              Text(
                                item['title'] as String,
                                style: TextStyle(
                                  color: !isAccessible ? Colors.grey : null,
                                ),
                              ),
                              if (unreadCount > 0 && isAccessible)
                                Container(
                                  margin: EdgeInsets.only(left: 8),
                                  padding: EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: Color(0xFFFF6B88).withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    'New messages',
                                    style: TextStyle(
                                      color: Color(0xFFFF6B88),
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          onTap: !isAccessible
                              ? () {
                                  Navigator.pop(context);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                        content: Text(
                                            'Silakan login terlebih dahulu')),
                                  );
                                }
                              : () {
                                  Navigator.pop(context);
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                        builder: (context) => ChatScreen()),
                                  );
                                },
                        );
                      },
                    );
                  }

                  return ListTile(
                    leading: Icon(
                      item['icon'] as IconData,
                      color: item['color'] as Color,
                    ),
                    title: Text(
                      item['title'] as String,
                      style: TextStyle(
                        color: !isAccessible ? Colors.grey : null,
                      ),
                    ),
                    onTap: !isAccessible
                        ? () {
                            Navigator.pop(context);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                  content:
                                      Text('Silakan login terlebih dahulu')),
                            );
                          }
                        : () {
                            Navigator.pop(context); // Close drawer
                            if (menuItems[index]['title'] == 'Tabungan') {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => TabunganScreen(),
                                ),
                              );
                            } else if (menuItems[index]['title'] == 'Chat') {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => ChatScreen(),
                                ),
                              );
                            } else if (menuItems[index]['title'] ==
                                'Kenangan') {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => KenanganScreen(),
                                ),
                              );
                            } else if (menuItems[index]['title'] ==
                                'Aktivitas') {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => JanjiScreen(),
                                ),
                              );
                            } else if (menuItems[index]['title'] ==
                                'Notifikasi') {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => NotifikasiScreen(),
                                ),
                              );
                            }
                            // Add other navigation cases here
                          },
                  );
                },
              ),
            ),
            Divider(),
            ListTile(
              leading: Icon(Icons.logout, color: Color(0xFFFF6B88)),
              title: Text('Logout'),
              onTap: () async {
                final auth = Provider.of<AuthProvider>(context, listen: false);
                await auth.logout();
                if (context.mounted) {
                  Navigator.pushReplacementNamed(context, '/');
                }
              },
            ),
            SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildAppBar() {
    return Builder(
      builder: (BuildContext context) => Container(
        padding: EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(20)),
          boxShadow: [
            BoxShadow(
              color: Colors.pink.withOpacity(0.1),
              blurRadius: 10,
              offset: Offset(0, 5),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconButton(
              icon: Icon(Icons.menu, color: Color(0xFFFF6B88), size: 28),
              onPressed: () => Scaffold.of(context).openDrawer(),
            ),
            Row(
              children: [
                Icon(Icons.favorite, color: Color(0xFFFF6B88), size: 24),
                SizedBox(width: 8),
                Text(
                  'Love Story',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFFFF6B88),
                    letterSpacing: 1,
                  ),
                ),
              ],
            ),
            Stack(
              children: [
                IconButton(
                  icon: Icon(Icons.notifications_none_rounded,
                      color: Color(0xFFFF6B88), size: 28),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (context) => NotifikasiScreen()),
                    );
                  },
                ),
                Positioned(
                  right: 8,
                  top: 8,
                  child: Container(
                    padding: EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '2',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileCard() {
    return Builder(
      builder: (BuildContext context) => Container(
        margin: EdgeInsets.symmetric(vertical: 16),
        child: Column(
          children: [
            Container(
              padding: EdgeInsets.symmetric(horizontal: 24, vertical: 20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  stops: [0.1, 0.6, 0.9],
                  colors: [
                    Color(0xFFFF6B88).withOpacity(0.95),
                    Color(0xFFFF7993),
                    Color(0xFFFF90A6),
                  ],
                ),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: Color(0xFFFF6B88).withOpacity(0.3),
                    spreadRadius: 3,
                    blurRadius: 20,
                    offset: Offset(0, 8),
                  ),
                  BoxShadow(
                    color: Colors.white.withOpacity(0.2),
                    spreadRadius: -2,
                    blurRadius: 6,
                    offset: Offset(-4, -4),
                  ),
                ],
              ),
              child: Stack(
                children: [
                  Positioned(
                    right: -20,
                    top: -20,
                    child: Icon(
                      Icons.favorite,
                      size: 100,
                      color: Colors.white.withOpacity(0.1),
                    ),
                  ),
                  Row(
                    children: [
                      Container(
                        padding: EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black12,
                              spreadRadius: 1,
                              blurRadius: 5,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                        child: CircleAvatar(
                          radius: 32,
                          backgroundColor: Colors.white,
                          child: Icon(
                            Icons.favorite,
                            color: Color(0xFFFF6B88),
                            size: 38,
                          ),
                        ),
                      ),
                      SizedBox(width: 20),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ShaderMask(
                              shaderCallback: (bounds) => LinearGradient(
                                colors: [
                                  Colors.white,
                                  Colors.white.withOpacity(0.9),
                                ],
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                              ).createShader(bounds),
                              child: Text(
                                'Hallo Sayang !!',
                                style: TextStyle(
                                  fontSize: 28,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                  letterSpacing: 0.5,
                                  height: 1.2,
                                  shadows: [
                                    Shadow(
                                      color: Colors.black12,
                                      offset: Offset(2, 2),
                                      blurRadius: 4,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            SizedBox(height: 8),
                            Row(
                              children: [
                                Icon(
                                  Icons.favorite,
                                  color: Colors.white,
                                  size: 16,
                                ),
                                SizedBox(width: 6),
                                Text(
                                  'Love Story',
                                  style: TextStyle(
                                    fontSize: 16,
                                    color: Colors.white.withOpacity(0.95),
                                    fontWeight: FontWeight.w500,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                                Container(
                                  margin: EdgeInsets.only(left: 8),
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.2),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    '❤️',
                                    style: TextStyle(
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            SizedBox(height: 16),
            Container(
              height: 100,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  _buildQuickActionCard(
                    context,
                    'Add Memory',
                    Icons.add_photo_alternate,
                    () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => KenanganScreen()),
                    ),
                  ),
                  _buildQuickActionCard(
                    context,
                    'Chat Now',
                    Icons.chat_bubble_outline,
                    () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => ChatScreen()),
                    ),
                  ),
                  _buildQuickActionCard(
                    context,
                    'Save Money',
                    Icons.savings_outlined,
                    () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => TabunganScreen()),
                    ),
                  ),
                  _buildQuickActionCard(
                    context,
                    'Set Goals',
                    Icons.flag_outlined,
                    () {}, // Add your goals screen
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickActionCard(
      BuildContext context, String title, IconData icon, VoidCallback onTap) {
    if (title == 'Chat Now') {
      final auth = Provider.of<AuthProvider>(context, listen: false);
      if (!auth.isAuthenticated) {
        return _buildBasicQuickActionCard(title, icon, onTap);
      }

      return StreamBuilder<DatabaseEvent>(
        stream: FirebaseDatabase.instance
            .ref('chats/global/messages')
            .orderByChild('read')
            .equalTo(false)
            .onValue,
        builder: (context, snapshot) {
          int unreadCount = 0;
          if (snapshot.hasData && snapshot.data?.snapshot.value != null) {
            try {
              final messages = Map<String, dynamic>.from(
                  snapshot.data!.snapshot.value as Map);
              final currentUserId = auth.currentUserId;
              unreadCount = messages.values.where((msg) {
                return msg['senderId'] != currentUserId;
              }).length;
            } catch (e) {
              print('Error parsing chat data: $e');
            }
          }

          return Container(
            margin: EdgeInsets.only(right: 16),
            width: 100,
            child: InkWell(
              onTap: onTap,
              child: Container(
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.pink.withOpacity(0.1),
                      spreadRadius: 1,
                      blurRadius: 4,
                    ),
                  ],
                ),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(
                          height: 32,
                          width: 32,
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Icon(icon, color: Color(0xFFFF6B88), size: 32),
                              if (unreadCount > 0)
                                Positioned(
                                  top: -5,
                                  right: -5,
                                  child: Container(
                                    padding: EdgeInsets.all(4),
                                    decoration: BoxDecoration(
                                      color: Colors.red,
                                      shape: BoxShape.circle,
                                      border: Border.all(color: Colors.white, width: 2),
                                    ),
                                    constraints: BoxConstraints(
                                      minWidth: 18,
                                      minHeight: 18,
                                    ),
                                    child: Text(
                                      unreadCount.toString(),
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        SizedBox(height: 8),
                        Text(
                          title,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFFFF6B88),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );
    }

    return _buildBasicQuickActionCard(title, icon, onTap);
  }

  Widget _buildBasicQuickActionCard(String title, IconData icon, VoidCallback onTap) {
    return Container(
      margin: EdgeInsets.only(right: 16),
      width: 100,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.pink.withOpacity(0.1),
                spreadRadius: 1,
                blurRadius: 4,
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: Color(0xFFFF6B88), size: 32),
              SizedBox(height: 8),
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFFFF6B88),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryCard(
      String title, String value, IconData icon, String subtitle, Color color) {
    return Container(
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(icon, color: color, size: 30),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  title,
                  style: TextStyle(
                    color: color,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 12),
          Text(
            value,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Color.fromARGB(255, 140, 138, 139),
            ),
          ),
          SizedBox(height: 4),
          Text(
            subtitle,
            style: TextStyle(
              color: Colors.grey[600],
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFeatureGrid(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Builder(
                builder: (context) {
                  final auth =
                      Provider.of<AuthProvider>(context, listen: false);
                  if (!auth.isAuthenticated) {
                    return _buildSummaryCard(
                      'Total Tabungan',
                      'Rp 0',
                      Icons.savings,
                      'Silakan login terlebih dahulu',
                      Color(0xFFFF90A6),
                    );
                  }

                  return StreamBuilder<DocumentSnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('users')
                        .doc(
                            'shared_savings') // Use a shared document for all users
                        .snapshots(),
                    builder: (context, userSnapshot) {
                      final targetTabungan = userSnapshot.hasData &&
                              userSnapshot.data!.exists
                          ? (userSnapshot.data!.data()
                                  as Map<String, dynamic>)['targetTabungan'] ??
                              0
                          : 0;

                      return StreamBuilder<QuerySnapshot>(
                        stream: FirebaseFirestore.instance
                            .collection('transactions')
                            .snapshots(), // Remove userId filter to get all transactions
                        builder: (BuildContext context,
                            AsyncSnapshot<QuerySnapshot> snapshot) {
                          if (!snapshot.hasData) {
                            return _buildSummaryCard(
                              'Total Tabungan',
                              'Rp 0',
                              Icons.savings,
                              'Memuat data...',
                              Color(0xFFFF90A6),
                            );
                          }

                          double totalPemasukan = 0;
                          double totalPengeluaran = 0;

                          for (var doc in snapshot.data?.docs ?? []) {
                            final data = doc.data() as Map<String, dynamic>;
                            if (data['jenis'] == 'Pemasukan') {
                              totalPemasukan +=
                                  (data['jumlah'] ?? 0).toDouble();
                            } else if (data['jenis'] == 'Pengeluaran') {
                              totalPengeluaran +=
                                  (data['jumlah'] ?? 0).toDouble();
                            }
                          }

                          final totalTabungan =
                              totalPemasukan - totalPengeluaran;

                          // Remove redundant targetTabungan declaration
                          String progressText;
                          if (targetTabungan == 0) {
                            progressText = 'Target belum diset';
                          } else {
                            final progressPercent =
                                (totalTabungan / targetTabungan * 100)
                                    .clamp(0, 100);
                            progressText =
                                'Progress: ${progressPercent.toStringAsFixed(1)}% dari Rp ${targetTabungan.toStringAsFixed(0)}';
                          }

                          return Container(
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
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Icon(Icons.savings,
                                        color: Color(0xFFFF90A6), size: 30),
                                    Container(
                                      padding: EdgeInsets.symmetric(
                                          horizontal: 8, vertical: 4),
                                      decoration: BoxDecoration(
                                        color:
                                            Color(0xFFFF90A6).withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        'Total Tabungan',
                                        style: TextStyle(
                                          color: Color(0xFFFF90A6),
                                          fontSize: 14,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                SizedBox(height: 12),
                                Text(
                                  'Rp ${totalTabungan.toStringAsFixed(0)}',
                                  style: TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFFFF6B88),
                                  ),
                                ),
                                if (targetTabungan > 0) ...[
                                  SizedBox(height: 8),
                                  LinearProgressIndicator(
                                    value: (totalTabungan / targetTabungan)
                                        .clamp(0, 1),
                                    backgroundColor: Colors.grey[200],
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                        Color(0xFFFF6B88)),
                                  ),
                                ],
                                SizedBox(height: 4),
                                Text(
                                  progressText,
                                  style: TextStyle(
                                    color: Colors.grey[600],
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
        SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('kenangan')
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return _buildSummaryCard(
                      'Kenangan Bersama',
                      'Error',
                      Icons.photo_album,
                      'Gagal memuat data',
                      Color(0xFFFF7993),
                    );
                  }

                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return _buildSummaryCard(
                      'Kenangan Bersama',
                      'Loading...',
                      Icons.photo_album,
                      'Memuat data...',
                      Color(0xFFFF7993),
                    );
                  }

                  final totalKenangan = snapshot.data?.docs.length ?? 0;

                  // Hitung kenangan bulan ini
                  final now = DateTime.now();
                  final startOfMonth = DateTime(now.year, now.month, 1);

                  final kenanganBulanIni = snapshot.data?.docs.where((doc) {
                        final timestamp =
                            (doc.data() as Map)['createdAt'] as Timestamp?;
                        if (timestamp == null) return false;
                        return timestamp.toDate().isAfter(startOfMonth);
                      }).length ??
                      0;

                  return _buildSummaryCard(
                    'Kenangan Bersama',
                    '$totalKenangan Foto',
                    Icons.photo_album,
                    'Bulan ini: +$kenanganBulanIni foto',
                    Color(0xFFFF7993),
                  );
                },
              ),
            ),
            SizedBox(width: 16),
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('janji')
                    .where('status', isEqualTo: 'terpenuhi')
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return _buildSummaryCard(
                      'Janji Terpenuhi',
                      'Error',
                      Icons.check_circle,
                      'Gagal memuat data',
                      Color(0xFFFF6B88),
                    );
                  }

                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return _buildSummaryCard(
                      'Janji Terpenuhi',
                      'Loading...',
                      Icons.check_circle,
                      'Memuat data...',
                      Color(0xFFFF6B88),
                    );
                  }

                  final totalJanjiTerpenuhi = snapshot.data?.docs.length ?? 0;

                  // Hitung persentase janji terpenuhi
                  return StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('janji')
                        .snapshots(),
                    builder: (context, allJanjiSnapshot) {
                      final totalJanji = allJanjiSnapshot.data?.docs.length ?? 0;
                      final progress = totalJanji > 0
                          ? (totalJanjiTerpenuhi / totalJanji * 100)
                          : 0;

                      return _buildSummaryCard(
                        'Janji Terpenuhi',
                        '$totalJanjiTerpenuhi Janji',
                        Icons.check_circle,
                        'Progress: ${progress.toStringAsFixed(0)}%',
                        Color(0xFFFF6B88),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
        SizedBox(height: 16),
        _buildKenanganGrid(),
        SizedBox(height: 16),
        _buildPromiseTimeline(),
      ],
    );
  }

  Widget _buildKenanganGrid() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('kenangan')
          .orderBy('createdAt', descending: true)
          .limit(5)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('Error memuat kenangan'));
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(child: CircularProgressIndicator());
        }

        final kenangan = snapshot.data?.docs ?? [];

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Recent Memories',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFFFF6B88),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => DaftarKenanganScreen(),
                      ),
                    ),
                    icon: Icon(Icons.arrow_forward, size: 18),
                    label: Text('See All'),
                    style: TextButton.styleFrom(
                      foregroundColor: Color(0xFFFF6B88),
                    ),
                  ),
                ],
              ),
            ),
            Container(
              height: 200,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: kenangan.length,
                itemBuilder: (context, index) {
                  final data = kenangan[index].data() as Map<String, dynamic>;
                  return Container(
                    width: 160,
                    margin: EdgeInsets.only(right: 16),
                    child: GestureDetector(
                      onTap: () => _showDetailDialog(context, data),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.network(
                              data['imageUrl'] as String,
                              fit: BoxFit.cover,
                            ),
                            Container(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Colors.transparent,
                                    Colors.black87,
                                  ],
                                ),
                              ),
                            ),
                            Positioned(
                              bottom: 12,
                              left: 12,
                              right: 12,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    data['judul'] as String,
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  SizedBox(height: 4),
                                  Text(
                                    data['deskripsi'] as String,
                                    style: TextStyle(
                                      color: Colors.white70,
                                      fontSize: 12,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }

  void _showDetailDialog(BuildContext context, Map<String, dynamic> data) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(data['judul'] as String),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.network(data['imageUrl'] as String),
              SizedBox(height: 8),
              Text(data['deskripsi'] as String),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text('Tutup'),
            ),
          ],
        );
      },
    );
  }

  Widget _buildPromiseTimeline() {
    return Builder(
      builder: (BuildContext context) => Container(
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
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Jadwal & Janji',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFFFF6B88),
                  ),
                ),
                TextButton.icon(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (context) => DaftarJanjiScreen()),
                  ),
                  icon: Icon(Icons.arrow_forward, size: 18),
                  label: Text('See All'),
                  style: TextButton.styleFrom(
                    foregroundColor: Color(0xFFFF6B88),
                  ),
                ),
              ],
            ),
            SizedBox(height: 16),
            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('janji')
                  .orderBy('date', descending: false)
                  .limit(3)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(child: Text('Error memuat janji'));
                }

                if (snapshot.connectionState == ConnectionState.waiting) {
                  return Center(child: CircularProgressIndicator());
                }

                final janji = snapshot.data?.docs ?? [];

                if (janji.isEmpty) {
                  return Center(
                    child: Text('Belum ada janji yang dibuat'),
                  );
                }

                return ListView.builder(
                  shrinkWrap: true,
                  physics: NeverScrollableScrollPhysics(),
                  itemCount: janji.length,
                  itemBuilder: (context, index) {
                    final data = janji[index].data() as Map<String, dynamic>;
                    final date = (data['date'] as Timestamp).toDate();

                    IconData activityIcon;
                    switch (data['kategori']?.toLowerCase() ?? '') {
                      case 'makan':
                        activityIcon = Icons.restaurant;
                        break;
                      case 'nonton':
                        activityIcon = Icons.movie;
                        break;
                      case 'tabungan':
                        activityIcon = Icons.savings;
                        break;
                      default:
                        activityIcon = Icons.event;
                    }

                    return Container(
                      margin: EdgeInsets.only(bottom: 16),
                      child: Row(
                        children: [
                          Container(
                            padding: EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: _getStatusColor(data['status'] ?? '')
                                  .withOpacity(0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              activityIcon,
                              color: _getStatusColor(data['status'] ?? ''),
                            ),
                          ),
                          SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  data['title'] ?? '',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFFFF6B88),
                                  ),
                                ),
                                Text(
                                  data['description'] ?? '',
                                  style: TextStyle(
                                    color: Colors.grey[600],
                                    fontSize: 12,
                                  ),
                                ),
                                Text(
                                  '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute}',
                                  style: TextStyle(
                                    color:
                                        _getStatusColor(data['status'] ?? ''),
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'terpenuhi':
        return Color(0xFF4CAF50);
      case 'belum terpenuhi':
        return Color(0xFFFF6B88);
      default:
        return Color(0xFFFF7993);
    }
  }

  Widget _buildBottomNavigationBar() {
    return Builder(
      builder: (BuildContext context) => Container(
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.pink.withOpacity(0.1),
              spreadRadius: 2,
              blurRadius: 8,
            ),
          ],
        ),
        child: BottomNavigationBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          selectedItemColor: Color(0xFFFF6B88),
          unselectedItemColor: Colors.grey[400],
          items: [
            BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
            BottomNavigationBarItem(icon: Icon(Icons.search), label: 'Search'),
            BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profile'),
          ],
          onTap: (index) {
            if (index == 2) {
              // Profile tab
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => ProfileScreen()),
              );
            }
          },
        ),
      ),
    );
  }
}
