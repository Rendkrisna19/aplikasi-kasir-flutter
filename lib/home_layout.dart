import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'login_page.dart';
import 'home_cashier_page.dart'; 
import 'history_page.dart';
import 'admin_dashboard_page.dart'; // Import Dashboard
import 'manage_menu_page.dart';     // Import Manage Menu Page

class HomeLayout extends StatefulWidget {
  const HomeLayout({super.key});

  @override
  State<HomeLayout> createState() => _HomeLayoutState();
}

class _HomeLayoutState extends State<HomeLayout> {
  int _currentIndex = 0;

  void _logout() async {
    await FirebaseAuth.instance.signOut();
    if (mounted) Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const LoginPage()));
  }

  // DAFTAR HALAMAN UTAMA
  final List<Widget> _screens = [
    // Index 0: Kasir
    const HomeCashierPage(), 
    
    // Index 1: Riwayat
    const HistoryPage(),     
    
    // Index 2: Panel Admin (Dengan TabBar Nested)
    DefaultTabController(
      length: 2, // Ada 2 Tab: Dashboard & Menu
      child: Scaffold(
        appBar: AppBar(
          title: const Text("PANEL ADMIN", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          backgroundColor: Colors.white,
          foregroundColor: const Color(0xFF0D47A1),
          elevation: 0,
          toolbarHeight: 50,
          automaticallyImplyLeading: false, // Hilangkan back button default
          bottom: const TabBar(
            labelColor: Color(0xFF0D47A1),
            unselectedLabelColor: Colors.grey,
            indicatorColor: Color(0xFF0D47A1),
            indicatorSize: TabBarIndicatorSize.tab,
            tabs: [
              Tab(icon: Icon(Icons.dashboard_outlined), text: "Dashboard"),
              Tab(icon: Icon(Icons.restaurant_menu), text: "Kelola Menu"),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            AdminDashboardPage(), // Halaman Grafik
            ManageMenuPage(),     // Halaman List/Edit/Hapus Menu
          ],
        ),
      ),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // App Bar Utama hanya muncul kalau BUKAN di halaman Admin 
      // (Karena halaman Admin punya AppBar sendiri untuk TabBar-nya)
      appBar: _currentIndex == 2 ? null : AppBar(
        title: const Text("POS CAFFE", style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF0D47A1),
        foregroundColor: Colors.white,
        actions: [
          IconButton(icon: const Icon(Icons.exit_to_app), onPressed: _logout)
        ],
      ),
      
      body: _screens[_currentIndex],
      
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: Colors.grey, width: 0.5)),
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (index) => setState(() => _currentIndex = index),
          backgroundColor: Colors.white,
          selectedItemColor: const Color(0xFF0D47A1),
          unselectedItemColor: Colors.grey,
          type: BottomNavigationBarType.fixed,
          elevation: 0,
          items: const [
            BottomNavigationBarItem(icon: Icon(Icons.point_of_sale_sharp), label: "Kasir"),
            BottomNavigationBarItem(icon: Icon(Icons.receipt_long_sharp), label: "Riwayat"),
            BottomNavigationBarItem(icon: Icon(Icons.admin_panel_settings_sharp), label: "Admin"),
          ],
        ),
      ),
    );
  }
}