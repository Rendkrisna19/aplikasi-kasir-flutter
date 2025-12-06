import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw; // Widget khusus PDF
import 'package:printing/printing.dart'; // Untuk memunculkan dialog print
import 'package:flutter/services.dart' show rootBundle;

class ReceiptPage extends StatelessWidget {
  final String orderId;
  final int total;
  final int cash;
  final int change;
  final List items;
  final DateTime date;

  const ReceiptPage({
    super.key,
    required this.orderId,
    required this.total,
    required this.cash,
    required this.change,
    required this.items,
    required this.date,
  });

  // --- 1. FUNGSI UTAMA: CETAK STRUK (PDF) ---
  Future<void> _printReceipt(BuildContext context) async {
    // A. Load Logo dengan Aman
    pw.ImageProvider? imageProvider;
    try {
      imageProvider = await imageFromAssetBundle('assets/logo.png');
    } catch (e) {
      debugPrint("Logo tidak ditemukan: $e");
      imageProvider = null;
    }

    final currencyFormatter = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
    final dateFormatter = DateFormat('dd-MM-yyyy HH:mm');

    // B. Buat Dokumen PDF
    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async {
        final doc = pw.Document();

        // Gunakan Roll80 (Standar Printer Kasir)
        doc.addPage(
          pw.Page(
            pageFormat: PdfPageFormat.roll80,
            
            // --- PERBAIKAN UTAMA DI SINI (Ganti marginTop dll jadi margin) ---
            margin: const pw.EdgeInsets.all(10), 
            // -----------------------------------------------------------------

            build: (pw.Context context) {
              return pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.center,
                children: [
                  // --- HEADER ---
                  if (imageProvider != null)
                    pw.Image(imageProvider, width: 50, height: 50),
                  
                  pw.SizedBox(height: 5),
                  pw.Text("KOPI SENJA POS", style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 14)),
                  pw.Text("Jl. Sudirman No. 123, Medan", style: const pw.TextStyle(fontSize: 9)),
                  pw.Text("Telp: 0812-3456-7890", style: const pw.TextStyle(fontSize: 9)),
                  pw.Divider(),

                  // --- INFO TRANSAKSI ---
                  pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
                    pw.Text("No: #${orderId.substring(0, 5).toUpperCase()}", style: const pw.TextStyle(fontSize: 9)),
                    pw.Text(dateFormatter.format(date), style: const pw.TextStyle(fontSize: 9)),
                  ]),
                  pw.Divider(borderStyle: pw.BorderStyle.dashed),

                  // --- ITEM BELANJA ---
                  ...items.map((item) {
                    return pw.Padding(
                      padding: const pw.EdgeInsets.only(bottom: 2),
                      child: pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          pw.Expanded(
                            child: pw.Text("${item['qty']}x ${item['name']}", style: const pw.TextStyle(fontSize: 9))
                          ),
                          pw.Text(
                            currencyFormatter.format(item['price'] * item['qty']), 
                            style: const pw.TextStyle(fontSize: 9)
                          ),
                        ],
                      ),
                    );
                  }),
                  pw.Divider(borderStyle: pw.BorderStyle.dashed),

                  // --- TOTAL ---
                  pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
                    pw.Text("TOTAL", style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10)),
                    pw.Text(currencyFormatter.format(total), style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10)),
                  ]),
                  pw.SizedBox(height: 2),
                  pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
                    pw.Text("Tunai", style: const pw.TextStyle(fontSize: 9)),
                    pw.Text(currencyFormatter.format(cash), style: const pw.TextStyle(fontSize: 9)),
                  ]),
                  pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
                    pw.Text("Kembali", style: const pw.TextStyle(fontSize: 9)),
                    pw.Text(currencyFormatter.format(change), style: const pw.TextStyle(fontSize: 9)),
                  ]),
                  
                  pw.SizedBox(height: 15),
                  // Footer (Tanpa const agar aman)
                  pw.Text("-- TERIMA KASIH --", style: pw.TextStyle(fontSize: 9, fontStyle: pw.FontStyle.italic)),
                  pw.Text("Follow IG: @kopisenja", style: const pw.TextStyle(fontSize: 9)),
                ],
              );
            },
          ),
        );

        return doc.save();
      },
    );
  }

  // --- 2. TAMPILAN UI DI LAYAR HP ---
  @override
  Widget build(BuildContext context) {
    final currencyFormatter = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
    final dateFormatter = DateFormat('dd MMM yyyy, HH:mm');

    return Scaffold(
      backgroundColor: Colors.grey[200],
      appBar: AppBar(
        title: const Text("STRUK PEMBAYARAN", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        backgroundColor: const Color(0xFF0D47A1),
        foregroundColor: Colors.white,
        automaticallyImplyLeading: false, // Hilangkan tombol back default
        actions: [
          IconButton(
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.pop(context),
            tooltip: "Tutup",
          ),
          IconButton(
            icon: const Icon(Icons.print),
            onPressed: () => _printReceipt(context),
            tooltip: "Cetak Struk",
          ),
        ],
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              // CARD KERTAS STRUK
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 30, horizontal: 20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 10, offset: const Offset(0, 5))
                  ],
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(5), bottom: Radius.circular(5)),
                ),
                child: Column(
                  children: [
                    // --- HEADER TOKO ---
                    Image.asset(
                      'assets/logo.png', 
                      height: 60, 
                      width: 60,
                      errorBuilder: (context, error, stackTrace) {
                        return const Icon(Icons.store, size: 60, color: Color(0xFF0D47A1));
                      },
                    ),
                    const SizedBox(height: 10),
                    const Text("KOPI SENJA POS", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                    const Text("Jl. Sudirman No. 123, Medan", style: TextStyle(fontSize: 12, color: Colors.grey)),
                    const Text("Telp: 0812-3456-7890", style: TextStyle(fontSize: 12, color: Colors.grey)),
                    const Divider(thickness: 1, height: 30),

                    // --- STATUS SUKSES ---
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(color: Colors.green[50], borderRadius: BorderRadius.circular(5)),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: const [
                          Icon(Icons.check_circle, color: Colors.green, size: 16),
                          SizedBox(width: 5),
                          Text("Transaksi Berhasil", style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold, fontSize: 12)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    
                    // --- INFO TRANSAKSI ---
                    _rowDetail("No. Order", "#${orderId.substring(0, 5).toUpperCase()}", isBold: true),
                    const SizedBox(height: 5),
                    _rowDetail("Waktu", dateFormatter.format(date)),
                    
                    const Divider(thickness: 1, height: 30, color: Colors.black12),
                    
                    // --- LIST ITEM ---
                    ListView.builder(
                      shrinkWrap: true, 
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: items.length,
                      itemBuilder: (context, index) {
                        var item = items[index];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8.0),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text("${item['qty']}x  ${item['name']}", style: const TextStyle(fontSize: 14))
                              ),
                              Text(currencyFormatter.format(item['price'] * item['qty']), style: const TextStyle(fontSize: 14)),
                            ],
                          ),
                        );
                      },
                    ),

                    const Divider(thickness: 1, height: 30, color: Colors.black),

                    // --- TOTAL & BAYAR ---
                    _rowDetail("Total Tagihan", currencyFormatter.format(total), isBold: true, fontSize: 16),
                    const SizedBox(height: 8),
                    _rowDetail("Tunai (Cash)", currencyFormatter.format(cash), fontSize: 14),
                    const SizedBox(height: 8),
                    _rowDetail("Kembalian", currencyFormatter.format(change), isColor: true, fontSize: 14),
                    
                    const SizedBox(height: 40),
                    const Text("-- Terima Kasih --", style: TextStyle(fontStyle: FontStyle.italic, color: Colors.grey)),
                    const Text("Simpan struk ini sebagai bukti pembayaran", style: TextStyle(fontSize: 10, color: Colors.grey)),
                  ],
                ),
              ),
              
              const SizedBox(height: 20),

              // TOMBOL PRINT BESAR
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0D47A1),
                    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero)
                  ),
                  onPressed: () => _printReceipt(context), 
                  icon: const Icon(Icons.print, color: Colors.white),
                  label: const Text("CETAK STRUK", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              ),
              
              const SizedBox(height: 10),

              // TOMBOL TRANSAKSI BARU
              SizedBox(
                width: double.infinity,
                height: 50,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Color(0xFF0D47A1)),
                    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero)
                  ),
                  onPressed: () => Navigator.pop(context),
                  child: const Text("TRANSAKSI BARU", style: TextStyle(color: Color(0xFF0D47A1), fontWeight: FontWeight.bold)),
                ),
              )
            ],
          ),
        ),
      ),
    );
  }

  // Widget Helper untuk Baris Detail
  Widget _rowDetail(String label, String value, {bool isBold = false, bool isColor = false, double fontSize = 14}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: TextStyle(fontWeight: isBold ? FontWeight.bold : FontWeight.normal, fontSize: fontSize, color: Colors.black87)),
        Text(value, style: TextStyle(
          fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
          fontSize: fontSize,
          color: isColor ? Colors.green[700] : Colors.black
        )),
      ],
    );
  }
}