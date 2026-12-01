import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'energy_repository.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  final _repo = EnergyRepository();
  final _formKey = GlobalKey<FormState>();

  // 5 Controller / State Input untuk Form
  final _namaCtrl = TextEditingController();
  final _dayaCtrl = TextEditingController();
  final _durasiCtrl = TextEditingController();
  final _tanggalCtrl = TextEditingController();
  String _selectedKategori = 'Pendingin & Suhu';

  final List<String> _kategoriList = [
    'Pendingin & Suhu',
    'Elektronik & Hiburan',
    'Peralatan Dapur',
    'Pencahayaan',
    'Lainnya',
  ];

  int _currentIndex = 0;
  late Future<List<EnergyRecord>> _recordsFuture;
  int? _editingId;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _tanggalCtrl.text = _todayString();
    _recordsFuture = _repo.fetchAll();
  }

  String _todayString() {
    final now = DateTime.now();
    return '${now.year.toString().padLeft(4, '0')}-'
        '${now.month.toString().padLeft(2, '0')}-'
        '${now.day.toString().padLeft(2, '0')}';
  }

  void _refreshData() {
    setState(() {
      _recordsFuture = _repo.fetchAll();
    });
  }

  void _resetForm() {
    _formKey.currentState?.reset();
    _namaCtrl.clear();
    _dayaCtrl.clear();
    _durasiCtrl.clear();
    _selectedKategori = _kategoriList.first;
    _tanggalCtrl.text = _todayString();
    _editingId = null;
  }

  void _startEdit(EnergyRecord item) {
    setState(() {
      _editingId = item['id'] as int;
      _namaCtrl.text = item['nama_perangkat'] as String;
      _dayaCtrl.text = item['daya_watt'].toString();
      _durasiCtrl.text = item['durasi_jam'].toString();
      _selectedKategori = _kategoriList.contains(item['kategori'])
          ? item['kategori'] as String
          : _kategoriList.last;
      _tanggalCtrl.text = item['tanggal'] as String;
      _currentIndex = 1; // Pindah otomatis ke tab Form
    });
  }

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  Future<void> _pickDate() async {
    final initial = DateTime.tryParse(_tanggalCtrl.text) ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2024),
      lastDate: DateTime(2030),
    );
    if (picked != null) {
      setState(() {
        _tanggalCtrl.text = '${picked.year.toString().padLeft(4, '0')}-'
            '${picked.month.toString().padLeft(2, '0')}-'
            '${picked.day.toString().padLeft(2, '0')}';
      });
    }
  }

  Future<void> _runAction(Future<void> Function() action, {String? successMsg}) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
      if (successMsg != null) _showSnack(successMsg);
    } catch (error) {
      final text = switch (error) {
        PostgrestException e => e.message,
        AuthException e => e.message,
        StateError e => e.message,
        _ => 'Terjadi kesalahan. Periksa koneksi Anda.',
      };
      _showSnack(text);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _saveRecord() async {
    if (_busy || !_formKey.currentState!.validate()) return;

    final id = _editingId;
    final nama = _namaCtrl.text.trim();
    final daya = int.parse(_dayaCtrl.text.trim());
    final durasi = double.parse(_durasiCtrl.text.trim().replaceAll(',', '.'));
    final kategori = _selectedKategori;
    final tanggal = _tanggalCtrl.text.trim();

    await _runAction(
      () async {
        if (id == null) {
          await _repo.addRecord(
            namaPerangkat: nama,
            dayaWatt: daya,
            durasiJam: durasi,
            kategori: kategori,
            tanggal: tanggal,
          );
        } else {
          await _repo.updateRecord(
            id: id,
            namaPerangkat: nama,
            dayaWatt: daya,
            durasiJam: durasi,
            kategori: kategori,
            tanggal: tanggal,
          );
        }
        if (!mounted) return;
        setState(() {
          _resetForm();
          _currentIndex = 2; // Kembali ke tab Riwayat setelah simpan
          _recordsFuture = _repo.fetchAll();
        });
      },
      successMsg: id == null
          ? 'Data konsumsi energi berhasil ditambahkan!'
          : 'Data konsumsi energi berhasil diperbarui!',
    );
  }

  Future<void> _confirmDelete(int id, String namaPerangkat) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Hapus Data Energi?'),
        content: Text('Yakin ingin menghapus catatan "$namaPerangkat"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (!mounted || confirmed != true) return;
    await _runAction(
      () async {
        await _repo.deleteRecord(id);
        if (!mounted) return;
        if (_editingId == id) _resetForm();
        _refreshData();
      },
      successMsg: 'Data berhasil dihapus.',
    );
  }

  @override
  void dispose() {
    _namaCtrl.dispose();
    _dayaCtrl.dispose();
    _durasiCtrl.dispose();
    _tanggalCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final userEmail = Supabase.instance.client.auth.currentUser?.email ?? 'Pengguna';

    return Scaffold(
      appBar: AppBar(
        title: const Text('SmartEnergy'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            icon: const Icon(Icons.refresh),
            onPressed: _busy ? null : _refreshData,
          ),
          IconButton(
            tooltip: 'Keluar',
            icon: const Icon(Icons.logout),
            onPressed: _busy
                ? null
                : () => _runAction(() => Supabase.instance.client.auth.signOut()),
          ),
        ],
      ),
      body: FutureBuilder<List<EnergyRecord>>(
        future: _recordsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Gagal memuat data konsumsi energi.'),
                  const SizedBox(height: 8),
                  FilledButton(onPressed: _refreshData, child: const Text('Muat Ulang')),
                ],
              ),
            );
          }

          final records = snapshot.data ?? [];

          return IndexedStack(
            index: _currentIndex,
            children: [
              _buildDashboardTab(userEmail, records),
              _buildFormTab(),
              _buildHistoryTab(records),
            ],
          );
        },
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard_rounded),
            label: 'Ringkasan',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.add_circle_outline),
            label: 'Catat Daya',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.list_alt_rounded),
            label: 'Riwayat',
          ),
        ],
      ),
    );
  }

  // MENU 1: HALAMAN UTAMA (RINGKASAN DATA)
  Widget _buildDashboardTab(String userEmail, List<EnergyRecord> records) {
    double totalKwh = 0;
    for (final r in records) {
      totalKwh += (r['konsumsi_kwh'] as num).toDouble();
    }
    // Estimasi tarif listrik rumah tangga R1 ~ Rp 1.445 / kWh
    final estimasiBiaya = (totalKwh * 1445).round();
    final isHemat = totalKwh <= 15.0;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          color: Colors.green.shade800,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Halo, $userEmail',
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Total Konsumsi Listrik Tercatat',
                  style: TextStyle(color: Colors.white, fontSize: 16),
                ),
                const SizedBox(height: 4),
                Text(
                  '${totalKwh.toStringAsFixed(2)} kWh',
                  style: const TextStyle(
                    color: Colors.amberAccent,
                    fontSize: 34,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Estimasi Biaya: Rp $estimasiBiaya',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      const Icon(Icons.devices_other, color: Colors.green, size: 30),
                      const SizedBox(height: 6),
                      Text(
                        '${records.length} Catatan',
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      const Text('Total Aktivitas', style: TextStyle(color: Colors.black54)),
                    ],
                  ),
                ),
              ),
            ),
            Expanded(
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Icon(
                        isHemat ? Icons.eco_rounded : Icons.warning_amber_rounded,
                        color: isHemat ? Colors.green : Colors.orange,
                        size: 30,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        isHemat ? 'Hemat Energi' : 'Pemakaian Tinggi',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      const Text('Status Efisiensi', style: TextStyle(color: Colors.black54)),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Card(
          child: ListTile(
            leading: const Icon(Icons.tips_and_updates, color: Colors.amber),
            title: const Text('Tips Penghematan SmartEnergy'),
            subtitle: Text(
              isHemat
                  ? 'Konsumsi listrik Anda terkendali. Matikan perangkat standby saat malam hari.'
                  : 'Konsumsi melebihi 15 kWh. Kurangi durasi penggunaan AC atau pemanas air.',
            ),
          ),
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: () => setState(() => _currentIndex = 1),
          icon: const Icon(Icons.add),
          label: const Text('Catat Penggunaan Perangkat Baru'),
        ),
      ],
    );
  }

  // MENU 2: FORM CREATE & UPDATE (5 INPUT WAJIB)
  Widget _buildFormTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _editingId == null
                  ? 'Tambah Catatan Konsumsi Energi'
                  : 'Edit Catatan Konsumsi Energi',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            // Input 1: Nama Perangkat
            TextFormField(
              controller: _namaCtrl,
              enabled: !_busy,
              decoration: const InputDecoration(
                labelText: '1. Nama Perangkat (mis. AC Kamar, Kulkas)',
                border: OutlineInputBorder(),
              ),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Nama perangkat wajib diisi' : null,
            ),
            const SizedBox(height: 14),
            // Input 2: Daya Listrik (Watt)
            TextFormField(
              controller: _dayaCtrl,
              enabled: !_busy,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: '2. Daya Listrik (Watt)',
                border: OutlineInputBorder(),
                suffixText: 'Watt',
              ),
              validator: (v) {
                final val = int.tryParse(v?.trim() ?? '');
                if (val == null || val <= 0) return 'Masukkan daya listrik valid (> 0 Watt)';
                return null;
              },
            ),
            const SizedBox(height: 14),
            // Input 3: Durasi Penggunaan (Jam)
            TextFormField(
              controller: _durasiCtrl,
              enabled: !_busy,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: '3. Durasi Penggunaan (Jam)',
                border: OutlineInputBorder(),
                suffixText: 'Jam',
              ),
              validator: (v) {
                final val = double.tryParse((v ?? '').trim().replaceAll(',', '.'));
                if (val == null || val <= 0 || val > 24) {
                  return 'Durasi harus antara 0.1 hingga 24 jam';
                }
                return null;
              },
            ),
            const SizedBox(height: 14),
            // Input 4: Kategori Perangkat
            DropdownButtonFormField<String>(
              key: ValueKey('kategori_$_selectedKategori'),
              initialValue: _selectedKategori,
              decoration: const InputDecoration(
                labelText: '4. Kategori Perangkat',
                border: OutlineInputBorder(),
              ),
              items: _kategoriList
                  .map((k) => DropdownMenuItem(value: k, child: Text(k)))
                  .toList(),
              onChanged: _busy
                  ? null
                  : (val) {
                      if (val != null) setState(() => _selectedKategori = val);
                    },
            ),
            const SizedBox(height: 14),
            // Input 5: Tanggal Pencatatan
            TextFormField(
              controller: _tanggalCtrl,
              readOnly: true,
              onTap: _busy ? null : _pickDate,
              decoration: const InputDecoration(
                labelText: '5. Tanggal Pencatatan',
                border: OutlineInputBorder(),
                suffixIcon: Icon(Icons.calendar_today),
              ),
              validator: (v) => (v == null || v.isEmpty) ? 'Tanggal wajib dipilih' : null,
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _busy ? null : _saveRecord,
              style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
              child: Text(_busy
                  ? 'Menyimpan...'
                  : (_editingId == null ? 'Simpan Data Energi' : 'Perbarui Data Energi')),
            ),
            if (_editingId != null) ...[
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: _busy ? null : () => setState(_resetForm),
                child: const Text('Batal Edit'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // MENU 3: RIWAYAT DATA (LISTVIEW.BUILDER + EDIT + DELETE)
  Widget _buildHistoryTab(List<EnergyRecord> records) {
    if (records.isEmpty) {
      return const Center(
        child: Text('Belum ada data penggunaan listrik.\nSilakan tambah di tab Catat Daya.',
            textAlign: TextAlign.center),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: records.length,
      itemBuilder: (context, index) {
        final item = records[index];
        final id = item['id'] as int;
        final nama = item['nama_perangkat'] as String;
        final daya = item['daya_watt'];
        final durasi = item['durasi_jam'];
        final kwh = item['konsumsi_kwh'];
        final kategori = item['kategori'];
        final tanggal = item['tanggal'];

        return Card(
          margin: const EdgeInsets.only(bottom: 10),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: Colors.green.shade100,
              child: Icon(Icons.electric_bolt, color: Colors.green.shade800),
            ),
            title: Text(
              '$nama ($kwh kWh)',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text(
              '$kategori • $daya W × $durasi jam\nTanggal: $tanggal',
            ),
            isThreeLine: true,
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: 'Edit',
                  icon: const Icon(Icons.edit, color: Colors.blue),
                  onPressed: _busy ? null : () => _startEdit(item),
                ),
                IconButton(
                  tooltip: 'Hapus',
                  icon: const Icon(Icons.delete, color: Colors.red),
                  onPressed: _busy ? null : () => _confirmDelete(id, nama),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
