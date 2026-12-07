import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'log_belajar.dart';
import 'log_belajar_repository.dart';
import 'startup_page.dart';
import 'auth_page.dart';

const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const String supabaseKey = String.fromEnvironment('SUPABASE_KEY');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (supabaseUrl.isEmpty || supabaseKey.isEmpty) {
    throw Exception(
      'SUPABASE_URL dan SUPABASE_KEY belum dikonfigurasi. '
      'Jalankan dengan --dart-define-from-file=supabase.json',
    );
  }

  await Supabase.initialize(
    url: supabaseUrl,
    publishableKey: supabaseKey,
  );

  runApp(const LiteraLogApp());
}

class LiteraLogApp extends StatelessWidget {
  const LiteraLogApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'LiteraLog SDG4 - 046',
      debugShowCheckedModeBanner: false,
      home: const StartupPage(),
    );
  }
}

class MainPage extends StatefulWidget {
  const MainPage({super.key});

  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> {
  final _repository = LogBelajarRepository();
  List<LogBelajar> _logs = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadLogs();
  }

  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red.shade700 : Colors.green.shade700,
      ),
    );
  }

  Future<void> _loadLogs() async {
    setState(() => _isLoading = true);
    try {
      final data = await _repository.getAllLogs();
      if (!mounted) return;
      setState(() => _logs = data);
    } on PostgrestException catch (e) {
      _showSnackBar('Gagal memuat data (${e.code}): ${e.message}', isError: true);
    } catch (e) {
      _showSnackBar('Kesalahan jaringan saat memuat data: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _signOut() async {
    try {
      await Supabase.instance.client.auth.signOut();
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const AuthPage()),
      );
    } catch (e) {
      _showSnackBar('Gagal keluar akun: $e', isError: true);
    }
  }

  String _formatDate(DateTime date) {
    return '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }

  Future<void> _openFormDialog({LogBelajar? existing}) async {
    final formKey = GlobalKey<FormState>();
    final materiController = TextEditingController(text: existing?.materi ?? '');
    final sumberController = TextEditingController(text: existing?.sumberBelajar ?? '');
    final durasiController = TextEditingController(
      text: existing != null ? existing.durasiMenit.toString() : '',
    );
    DateTime selectedDate = existing?.tanggal ?? DateTime.now();

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(existing == null ? 'Tambah Log Belajar' : 'Ubah Log Belajar'),
              content: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextFormField(
                        controller: materiController,
                        decoration: const InputDecoration(
                          labelText: 'Materi Pelajaran',
                          hintText: 'Contoh: Flutter RLS & PostgreSQL',
                        ),
                        validator: (v) =>
                            (v == null || v.trim().isEmpty) ? 'Materi wajib diisi' : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: sumberController,
                        decoration: const InputDecoration(
                          labelText: 'Sumber Belajar',
                          hintText: 'Contoh: Dokumentasi Supabase / Buku',
                        ),
                        validator: (v) =>
                            (v == null || v.trim().isEmpty) ? 'Sumber belajar wajib diisi' : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: durasiController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Durasi (Menit)',
                          hintText: 'Contoh: 45',
                        ),
                        validator: (v) {
                          final parsed = int.tryParse(v?.trim() ?? '');
                          if (parsed == null || parsed <= 0) {
                            return 'Masukkan angka durasi > 0';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Tanggal: ${_formatDate(selectedDate)}'),
                          TextButton.icon(
                            icon: const Icon(Icons.calendar_today, size: 18),
                            label: const Text('Pilih'),
                            onPressed: () async {
                              final picked = await showDatePicker(
                                context: context,
                                initialDate: selectedDate,
                                firstDate: DateTime(2020),
                                lastDate: DateTime(2030),
                              );
                              if (picked != null) {
                                setDialogState(() => selectedDate = picked);
                              }
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                  child: const Text('Batal'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    if (!formKey.currentState!.validate()) return;
                    try {
                      final materi = materiController.text.trim();
                      final sumber = sumberController.text.trim();
                      final durasi = int.parse(durasiController.text.trim());

                      if (existing == null) {
                        await _repository.createLog(
                          materi: materi,
                          sumberBelajar: sumber,
                          durasiMenit: durasi,
                          tanggal: selectedDate,
                        );
                      } else {
                        await _repository.updateLog(
                          id: existing.id,
                          materi: materi,
                          sumberBelajar: sumber,
                          durasiMenit: durasi,
                          tanggal: selectedDate,
                        );
                      }
                      if (dialogContext.mounted) {
                        Navigator.of(dialogContext).pop(true);
                      }
                    } on PostgrestException catch (e) {
                      _showSnackBar('Error database: ${e.message}', isError: true);
                    } catch (e) {
                      _showSnackBar('Error jaringan: $e', isError: true);
                    }
                  },
                  child: const Text('Simpan'),
                ),
              ],
            );
          },
        );
      },
    );

    materiController.dispose();
    sumberController.dispose();
    durasiController.dispose();

    if (saved == true) {
      _showSnackBar(
        existing == null ? 'Log belajar berhasil ditambahkan' : 'Log belajar diperbarui',
      );
      await _loadLogs();
    }
  }

  Future<void> _confirmAndDelete(LogBelajar log) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Konfirmasi Hapus'),
        content: Text('Yakin ingin menghapus catatan "${log.materi}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await _repository.deleteLog(log.id);
      _showSnackBar('Log belajar berhasil dihapus');
      await _loadLogs();
    } on PostgrestException catch (e) {
      _showSnackBar('Gagal menghapus data: ${e.message}', isError: true);
    } catch (e) {
      _showSnackBar('Kesalahan jaringan saat menghapus: $e', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final userEmail = Supabase.instance.client.auth.currentUser?.email ?? '-';

    return Scaffold(
      appBar: AppBar(
        title: const Text('LiteraLog SDG4 - 046'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadLogs,
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: _signOut,
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            color: Colors.red.shade50,
            child: Text(
              'Akun aktif: $userEmail',
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _logs.isEmpty
                    ? const Center(
                        child: Text(
                          'Belum ada catatan belajar.\nTekan tombol + untuk menambah.',
                          textAlign: TextAlign.center,
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _loadLogs,
                        child: ListView.builder(
                          padding: const EdgeInsets.all(12),
                          itemCount: _logs.length,
                          itemBuilder: (context, index) {
                            final item = _logs[index];
                            return Card(
                              margin: const EdgeInsets.only(bottom: 10),
                              child: ListTile(
                                leading: Icon(Icons.book, size: 56),
                                title: Text(
                                  item.materi,
                                  style: const TextStyle(fontWeight: FontWeight.bold),
                                ),
                                subtitle: Text(
                                  'Sumber: ${item.sumberBelajar}\nTanggal: ${_formatDate(item.tanggal)}',
                                ),
                                isThreeLine: true,
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.edit_outlined),
                                      onPressed: () => _openFormDialog(existing: item),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete_outline, color: Colors.red),
                                      onPressed: () => _confirmAndDelete(item),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.red.shade50,
        onPressed: () => _openFormDialog(),
        child: const Icon(Icons.add),
      ),
    );
  }
}