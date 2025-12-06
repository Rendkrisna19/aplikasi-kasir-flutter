import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fl_chart/fl_chart.dart'; // Library Chart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class AdminDashboardPage extends StatefulWidget {
  const AdminDashboardPage({super.key});

  @override
  State<AdminDashboardPage> createState() => _AdminDashboardPageState();
}

class _AdminDashboardPageState extends State<AdminDashboardPage> {
  // Variabel State
  DateTimeRange? _selectedDateRange;
  int _totalRevenue = 0;
  int _totalTransactions = 0;
  bool _isLoading = true;
  
  // Data untuk Grafik
  List<FlSpot> _chartSpots = [];
  List<String> _chartLabels = []; // Label tanggal di bawah grafik

  @override
  void initState() {
    super.initState();
    // Default: Tampilkan data 7 hari terakhir
    _selectedDateRange = DateTimeRange(
      start: DateTime.now().subtract(const Duration(days: 6)),
      end: DateTime.now(),
    );
    _fetchData();
  }

  // --- FUNGSI AMBIL DATA & FILTER ---
  Future<void> _fetchData() async {
    setState(() => _isLoading = true);

    try {
      // 1. Query Firestore berdasarkan Range Tanggal
      // Kita perlu set jam start ke 00:00:00 dan end ke 23:59:59 agar akurat
      DateTime start = DateTime(_selectedDateRange!.start.year, _selectedDateRange!.start.month, _selectedDateRange!.start.day, 0, 0, 0);
      DateTime end = DateTime(_selectedDateRange!.end.year, _selectedDateRange!.end.month, _selectedDateRange!.end.day, 23, 59, 59);

      QuerySnapshot query = await FirebaseFirestore.instance
          .collection('orders')
          .where('created_at', isGreaterThanOrEqualTo: start)
          .where('created_at', isLessThanOrEqualTo: end)
          .get();

      // 2. Olah Data (Hitung Total & Grouping per Hari)
      int tempRevenue = 0;
      int tempTrx = query.docs.length;
      
      // Map untuk menyimpan total per tanggal: "2023-10-01" -> 50000
      Map<String, int> dailyRevenue = {};

      // Inisialisasi Map dengan 0 untuk semua tanggal dalam range (biar grafik tidak bolong)
      for (int i = 0; i <= end.difference(start).inDays; i++) {
        DateTime date = start.add(Duration(days: i));
        String key = DateFormat('yyyy-MM-dd').format(date);
        dailyRevenue[key] = 0;
      }

      for (var doc in query.docs) {
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
        int total = data['total_amount'] ?? 0;
        Timestamp? timestamp = data['created_at'];
        
        // Hitung Grand Total
        tempRevenue += total;

        // Grouping untuk Chart
        if (timestamp != null) {
          String dateKey = DateFormat('yyyy-MM-dd').format(timestamp.toDate());
          if (dailyRevenue.containsKey(dateKey)) {
            dailyRevenue[dateKey] = (dailyRevenue[dateKey]! + total);
          }
        }
      }

      // 3. Konversi Map ke Data Chart (FlSpot)
      List<FlSpot> spots = [];
      List<String> labels = [];
      int index = 0;
      
      dailyRevenue.forEach((key, value) {
        spots.add(FlSpot(index.toDouble(), value.toDouble()));
        // Label format tgl/bln (contoh: 05/10)
        DateTime d = DateTime.parse(key);
        labels.add(DateFormat('dd/MM').format(d));
        index++;
      });

      setState(() {
        _totalRevenue = tempRevenue;
        _totalTransactions = tempTrx;
        _chartSpots = spots;
        _chartLabels = labels;
        _isLoading = false;
      });

    } catch (e) {
      print("Error Fetch Dashboard: $e");
      setState(() => _isLoading = false);
    }
  }

  // --- FUNGSI PILIH TANGGAL ---
  Future<void> _pickDateRange() async {
    DateTimeRange? newRange = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      initialDateRange: _selectedDateRange,
      builder: (context, child) {
        return Theme(
          data: ThemeData.light().copyWith(
            primaryColor: const Color(0xFF0D47A1),
            colorScheme: const ColorScheme.light(primary: Color(0xFF0D47A1)),
            buttonTheme: const ButtonThemeData(textTheme: ButtonTextTheme.primary),
          ),
          child: child!,
        );
      },
    );

    if (newRange != null) {
      setState(() => _selectedDateRange = newRange);
      _fetchData(); // Refresh data
    }
  }

  final currencyFormatter = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator())
        : ListView(
            padding: const EdgeInsets.all(20),
            children: [
              // HEADER & FILTER
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    "DASHBOARD",
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Color(0xFF0D47A1)),
                  ),
                  ElevatedButton.icon(
                    onPressed: _pickDateRange,
                    icon: const Icon(Icons.calendar_month),
                    label: Text(
                      "${DateFormat('dd MMM').format(_selectedDateRange!.start)} - ${DateFormat('dd MMM').format(_selectedDateRange!.end)}",
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: const Color(0xFF0D47A1),
                      elevation: 0,
                      side: const BorderSide(color: Color(0xFF0D47A1)),
                      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero), // KOTAK
                    ),
                  )
                ],
              ),
              const SizedBox(height: 20),

              // GRID RINGKASAN (CARD KOTAK)
              Row(
                children: [
                  // CARD 1: TOTAL PENDAPATAN
                  Expanded(child: _buildSummaryCard("Total Pendapatan", currencyFormatter.format(_totalRevenue), Icons.monetization_on, Colors.green)),
                  const SizedBox(width: 15),
                  // CARD 2: TOTAL TRANSAKSI
                  Expanded(child: _buildSummaryCard("Total Transaksi", "$_totalTransactions Order", Icons.shopping_cart, Colors.orange)),
                ],
              ),
              
              const SizedBox(height: 30),

              // CHART SECTION
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("Grafik Pendapatan", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    const SizedBox(height: 30),
                    
                    // WIDGET GRAFIK DARI FL_CHART
                    SizedBox(
                      height: 300,
                      child: _chartSpots.isEmpty 
                        ? const Center(child: Text("Tidak ada data di rentang ini."))
                        : LineChart(
                          LineChartData(
                            gridData: FlGridData(show: true, drawVerticalLine: false),
                            titlesData: FlTitlesData(
                              rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                              topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                              // Label Bawah (Tanggal)
                              bottomTitles: AxisTitles(
                                sideTitles: SideTitles(
                                  showTitles: true,
                                  getTitlesWidget: (value, meta) {
                                    int idx = value.toInt();
                                    if (idx >= 0 && idx < _chartLabels.length) {
                                      // Tampilkan label tiap kelipatan tertentu biar gak numpuk kalau datanya banyak
                                      if (_chartLabels.length > 10 && idx % 3 != 0) return const SizedBox();
                                      return Padding(
                                        padding: const EdgeInsets.only(top: 8.0),
                                        child: Text(_chartLabels[idx], style: const TextStyle(fontSize: 10)),
                                      );
                                    }
                                    return const SizedBox();
                                  },
                                ),
                              ),
                            ),
                            borderData: FlBorderData(show: true, border: Border.all(color: Colors.grey.shade300)),
                            lineBarsData: [
                              LineChartBarData(
                                spots: _chartSpots,
                                isCurved: true, // Garis melengkung halus
                                color: const Color(0xFF0D47A1),
                                barWidth: 3,
                                isStrokeCapRound: true,
                                dotData: FlDotData(show: true), // Titik-titik data
                                belowBarData: BarAreaData(
                                  show: true,
                                  color: const Color(0xFF0D47A1).withOpacity(0.1), // Arsiran bawah
                                ),
                              ),
                            ],
                          ),
                        ),
                    ),
                  ],
                ),
              ),
            ],
          ),
    );
  }

  // Widget Helper untuk Kartu Ringkasan
  Widget _buildSummaryCard(String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 30),
          const SizedBox(height: 10),
          Text(title, style: const TextStyle(color: Colors.grey, fontSize: 12)),
          const SizedBox(height: 5),
          FittedBox(
            child: Text(
              value, 
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.black87)
            ),
          ),
        ],
      ),
    );
  }
}