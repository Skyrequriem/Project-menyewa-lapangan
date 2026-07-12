import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: const FirebaseOptions(
      apiKey: "AIzaSyALH10T0U0fVK2EDVO3WdL9f3nraA7MnOs",
      authDomain: "mobile2malam.firebaseapp.com",
      projectId: "mobile2malam",
      storageBucket: "mobile2malam.firebasestorage.app",
      messagingSenderId: "886593102926",
      appId: "1:886593102926:web:e0a4c72c746b8a61290f1f",
    ),
  );
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Sewa Lapangan Olahraga Premium',
      theme: ThemeData(primarySwatch: Colors.teal, useMaterial3: true),
      home: const FormBookingScreen(),
    );
  }
}

class FormBookingScreen extends StatefulWidget {
  const FormBookingScreen({super.key});

  @override
  State<FormBookingScreen> createState() => _FormBookingScreenState();
}

class _FormBookingScreenState extends State<FormBookingScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _durationController = TextEditingController();

  String? _selectedCourtId;
  int _courtPricePerHour = 0;
  int _totalPrice = 0;

  String _selectedTime = "08:00";
  final List<String> _timeSlots = [
    "08:00",
    "09:00",
    "10:00",
    "11:00",
    "12:00",
    "13:00",
    "14:00",
    "15:00",
    "16:00",
    "17:00",
    "18:00",
    "19:00",
    "20:00",
    "21:00",
  ];

  // Tambahan Fitur: Variabel penyimpan tanggal pilihan customer
  DateTime _selectedDate = DateTime.now();

  bool _addShoes = false;
  bool _addVest = false;
  final int _shoesPrice = 20000;
  final int _vestPrice = 15000;

  final List<Map<String, dynamic>> _courtList = [
    {'id': 'lap_futsal_01', 'name': 'Lapangan Futsal', 'price': 50000},
    {'id': 'lap_badminton_01', 'name': 'Lapangan Badminton', 'price': 35000},
    {'id': 'lap_basket_01', 'name': 'Lapangan Basket', 'price': 45000},
  ];

  void _calculatePrice() {
    int duration = int.tryParse(_durationController.text) ?? 0;
    int basePrice = _courtPricePerHour * duration;

    int extraPrice = 0;
    if (_addShoes) extraPrice += _shoesPrice;
    if (_addVest) extraPrice += _vestPrice;

    setState(() {
      _totalPrice = basePrice + extraPrice;
    });
  }

  // Tambahan Fitur: Fungsi untuk memunculkan kalender (Date Picker)
  Future<void> _pickDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now(), // Tidak bisa pilih hari kemarin
      lastDate: DateTime.now().add(
        const Duration(days: 30),
      ), // Maksimal booking 30 hari ke depan
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  void _submitBooking() async {
    if (_nameController.text.isEmpty ||
        _selectedCourtId == null ||
        _totalPrice == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Harap lengkapi semua data form!')),
      );
      return;
    }

    // UBAH DISINI: Format diubah menjadi Day-Month-Year dengan 2 digit padding
    String day = _selectedDate.day.toString().padLeft(2, '0');
    String month = _selectedDate.month.toString().padLeft(2, '0');
    String year = _selectedDate.year.toString();
    String formattedDate = "$day-$month-$year";

    // Tampilkan indikator loading saat mengecek database
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) =>
          const Center(child: CircularProgressIndicator(color: Colors.teal)),
    );

    try {
      // Tambahan Fitur: Cek anti-bentrokan jadwal ke Firebase Firestore
      final existingBookings = await FirebaseFirestore.instance
          .collection('bookings')
          .where('courtId', isEqualTo: _selectedCourtId)
          .where('bookingDate', isEqualTo: formattedDate)
          .where('startTime', isEqualTo: _selectedTime)
          .get();

      if (!mounted) return;
      Navigator.pop(context); // Tutup loading indikator

      // Jika ada data yang cocok, berarti slot tersebut sudah di-booking orang lain
      if (existingBookings.docs.isNotEmpty) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.warning, color: Colors.orange),
                SizedBox(width: 8),
                Text('Jadwal Bentrok!'),
              ],
            ),
            content: const Text(
              'Maaf, lapangan dan jam tersebut sudah dipesan oleh orang lain. Silakan pilih jam atau lapangan lain.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('OK'),
              ),
            ],
          ),
        );
        return; // Hentikan fungsi agar tidak masuk ke database
      }

      // Jika lolos pengecekan, data baru dikirim ke Firebase
      await FirebaseFirestore.instance.collection('bookings').add({
        'courtId': _selectedCourtId,
        'customerName': _nameController.text,
        'customerPhone': _phoneController.text,
        'duration': int.parse(_durationController.text),
        'startTime': _selectedTime,
        'additionalFacilities': {
          'sewa_sepatu': _addShoes,
          'sewa_rompi': _addVest,
        },
        'totalPrice': _totalPrice,
        'bookingDate': formattedDate,
        'status': 'Pending Approval',
      });

      if (!mounted) return;

      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.check_circle, color: Colors.green),
              SizedBox(width: 8),
              Text('Booking Sukses!'),
            ],
          ),
          content: Text(
            'Halo ${_nameController.text}, pesanan Anda pada tanggal $formattedDate jam $_selectedTime WIB berhasil dikirim.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK'),
            ),
          ],
        ),
      );

      _nameController.clear();
      _phoneController.clear();
      _durationController.clear();
      setState(() {
        _selectedCourtId = null;
        _addShoes = false;
        _addVest = false;
        _totalPrice = 0;
        _selectedDate = DateTime.now();
      });
    } catch (e) {
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal: $e'), backgroundColor: Colors.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    String day = _selectedDate.day.toString().padLeft(2, '0');
    String month = _selectedDate.month.toString().padLeft(2, '0');
    String year = _selectedDate.year.toString();
    String dateText = "$day-$month-$year";

    return Scaffold(
      appBar: AppBar(
        title: const Text('E-Sport Court Booking'),
        backgroundColor: Colors.teal,
        foregroundColor: Colors.white,
        elevation: 2,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Form Pemesanan Lapangan',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Colors.teal,
              ),
            ),
            const SizedBox(height: 20),

            TextField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Nama Lengkap Penyewa',
                prefixIcon: Icon(Icons.person),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),

            TextField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Nomor WhatsApp Aktif',
                prefixIcon: Icon(Icons.phone),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),

            DropdownButtonFormField<String>(
              value: _selectedCourtId,
              hint: const Text('Pilih Jenis Lapangan'),
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.sports_soccer),
                border: OutlineInputBorder(),
              ),
              items: _courtList.map((court) {
                return DropdownMenuItem<String>(
                  value: court['id'],
                  child: Text("${court['name']} - Rp ${court['price']}/jam"),
                );
              }).toList(),
              onChanged: (value) {
                setState(() {
                  _selectedCourtId = value;
                  var selected = _courtList.firstWhere(
                    (element) => element['id'] == value,
                  );
                  _courtPricePerHour = selected['price'];
                  _calculatePrice();
                });
              },
            ),
            const SizedBox(height: 16),

            // Tambahan Fitur UI: Tombol Pilih Tanggal Main
            InkWell(
              onTap: _pickDate,
              child: InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'Tanggal Main',
                  prefixIcon: Icon(Icons.calendar_today),
                  border: OutlineInputBorder(),
                ),
                child: Text(dateText, style: const TextStyle(fontSize: 16)),
              ),
            ),
            const SizedBox(height: 16),

            DropdownButtonFormField<String>(
              value: _selectedTime,
              decoration: const InputDecoration(
                labelText: 'Pilih Jam Mulai Main',
                prefixIcon: Icon(Icons.access_time),
                border: OutlineInputBorder(),
              ),
              items: _timeSlots.map((time) {
                return DropdownMenuItem<String>(
                  value: time,
                  child: Text("Jam $time WIB"),
                );
              }).toList(),
              onChanged: (value) {
                setState(() {
                  _selectedTime = value!;
                });
              },
            ),
            const SizedBox(height: 16),

            TextField(
              controller: _durationController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Durasi Main (Jam)',
                prefixIcon: Icon(Icons.timer),
                border: OutlineInputBorder(),
              ),
              onChanged: (value) {
                _calculatePrice();
              },
            ),
            const SizedBox(height: 20),

            const Text(
              'Fasilitas Tambahan (Opsional):',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            CheckboxListTile(
              title: const Text('Sewa Sepatu Olahraga'),
              subtitle: Text('+ Rp $_shoesPrice'),
              value: _addShoes,
              activeColor: Colors.teal,
              onChanged: (value) {
                setState(() {
                  _addShoes = value!;
                  _calculatePrice();
                });
              },
            ),
            CheckboxListTile(
              title: const Text('Sewa Rompi Tim (1 Set)'),
              subtitle: Text('+ Rp $_vestPrice'),
              value: _addVest,
              activeColor: Colors.teal,
              onChanged: (value) {
                setState(() {
                  _addVest = value!;
                  _calculatePrice();
                });
              },
            ),
            const SizedBox(height: 20),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.teal.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.teal.shade300, width: 1.5),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Total Pembayaran:',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  Text(
                    'Rp $_totalPrice',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Colors.teal,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton(
                onPressed: _submitBooking,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.teal,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text(
                  'Konfirmasi & Sewa Lapangan',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
