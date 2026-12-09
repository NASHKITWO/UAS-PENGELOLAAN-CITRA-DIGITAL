import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:onnxruntime/onnxruntime.dart';
import 'disease_info.dart';

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Muhammad Ikhsan Tomat',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.green, useMaterial3: true),
      home: const Home(),
    );
  }
}

/// Hasil satu kali pemindaian.
class Hasil {
  final File file;
  final int lebar; // ukuran foto asli (piksel)
  final int tinggi;
  final List<double> prob; // probabilitas tiap kelas (sudah dikalibrasi)
  final List<double> box; // cx, cy, w, h (0..1)
  Hasil(this.file, this.lebar, this.tinggi, this.prob, this.box);
}

class _Out {
  final List<double> logit;
  final List<double> box;
  _Out(this.logit, this.box);
}

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  static const int size = 224; // sama dengan ukuran training
  OrtSession? _session;
  List<String> _kelas = [];
  double _suhu = 1.0;
  double _yakin = 0.90;
  double _ragu = 0.60;
  Hasil? _hasil;
  bool _sibuk = false;
  String? _pesan;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    try {
      OrtEnv.instance.init();
      final raw = await rootBundle.load('assets/model.onnx');
      _session = OrtSession.fromBuffer(raw.buffer.asUint8List(), OrtSessionOptions());
      _kelas = (await rootBundle.loadString('assets/classes.txt')).trim().split('\n');
      final kal = jsonDecode(await rootBundle.loadString('assets/kalibrasi.json')) as Map<String, dynamic>;
      _suhu = (kal['temperature'] as num).toDouble();
      _yakin = (kal['yakin'] as num).toDouble();
      _ragu = (kal['ragu'] as num).toDouble();
    } catch (e) {
      _pesan = 'Gagal memuat model: $e';
    }
    if (mounted) setState(() {});
  }

  List<double> _softmax(List<double> z, double t) {
    var m = z[0];
    for (final v in z) {
      if (v > m) m = v;
    }
    final e = z.map((v) => math.exp((v - m) / t)).toList();
    var s = 0.0;
    for (final v in e) {
      s += v;
    }
    return e.map((v) => v / s).toList();
  }

  /// Susun tensor NCHW piksel RGB 0..255, dengan flip opsional (untuk TTA).
  Float32List _tensor(Uint8List rgb, bool flipH, bool flipV) {
    final data = Float32List(3 * size * size);
    const plane = size * size;
    for (var y = 0; y < size; y++) {
      final sy = flipV ? size - 1 - y : y;
      for (var x = 0; x < size; x++) {
        final sx = flipH ? size - 1 - x : x;
        final s = (sy * size + sx) * 3;
        final i = y * size + x;
        data[i] = rgb[s].toDouble();
        data[plane + i] = rgb[s + 1].toDouble();
        data[2 * plane + i] = rgb[s + 2].toDouble();
      }
    }
    return data;
  }

  _Out _infer(Float32List data) {
    final input = OrtValueTensor.createTensorWithDataList(data, [1, 3, size, size]);
    final out = _session!.run(OrtRunOptions(), {'input': input});
    final logit = ((out[0]!.value as List)[0] as List).map((e) => (e as num).toDouble()).toList();
    final box = ((out[1]!.value as List)[0] as List).map((e) => (e as num).toDouble()).toList();
    input.release();
    for (final o in out) {
      o?.release();
    }
    return _Out(logit, box);
  }

  Future<void> _pindai(ImageSource sumber) async {
    if (_session == null || _sibuk) return;
    final x = await ImagePicker().pickImage(source: sumber);
    if (x == null) return;
    setState(() {
      _sibuk = true;
      _pesan = null;
    });
    await Future<void>.delayed(const Duration(milliseconds: 60)); // beri waktu UI menampilkan indikator
    try {
      final bytes = await x.readAsBytes();
      final decoded = img.decodeImage(bytes);
      if (decoded == null) throw Exception('Gambar tidak dapat dibaca');
      final upright = img.bakeOrientation(decoded); // putar foto kamera sesuai EXIF
      // bicubic = sama dengan resize saat training
      final im = img.copyResize(upright, width: size, height: size, interpolation: img.Interpolation.cubic);
      final rgb = Uint8List(size * size * 3);
      var k = 0;
      for (var y = 0; y < size; y++) {
        for (var xx = 0; xx < size; xx++) {
          final p = im.getPixel(xx, y);
          rgb[k++] = p.r.toInt();
          rgb[k++] = p.g.toInt();
          rgb[k++] = p.b.toInt();
        }
      }
      // TTA: asli, flip horizontal, flip vertikal, flip keduanya; hasilnya dirata-ratakan
      const kombinasi = <List<bool>>[
        [false, false],
        [true, false],
        [false, true],
        [true, true],
      ];
      final probSum = List<double>.filled(_kelas.length, 0.0);
      final boxSum = List<double>.filled(4, 0.0);
      for (final f in kombinasi) {
        final o = _infer(_tensor(rgb, f[0], f[1]));
        final p = _softmax(o.logit, _suhu);
        for (var i = 0; i < p.length; i++) {
          probSum[i] += p[i];
        }
        final b = List<double>.from(o.box);
        if (f[0]) b[0] = 1 - b[0];
        if (f[1]) b[1] = 1 - b[1];
        for (var i = 0; i < 4; i++) {
          boxSum[i] += b[i];
        }
      }
      final n = kombinasi.length.toDouble();
      final hasil = Hasil(File(x.path), upright.width, upright.height,
          probSum.map((v) => v / n).toList(), boxSum.map((v) => v / n).toList());
      setState(() {
        _hasil = hasil;
        _sibuk = false;
      });
    } catch (e) {
      setState(() {
        _pesan = 'Gagal memproses foto: $e';
        _sibuk = false;
      });
    }
  }

  double _k01(double v) => math.max(0.0, math.min(1.0, v));

  /// 0 = yakin, 1 = cukup yakin, 2 = tidak yakin
  int _tingkat(double p) => p >= _yakin ? 0 : (p >= _ragu ? 1 : 2);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Muhammad Ikhsan Tomat'),
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline),
            onPressed: () => showAboutDialog(
              context: context,
              applicationName: 'Muhammad Ikhsan Tomat',
              children: const [
                Text('UAS Pengelolaan Citra Digital\nMuhammad Ikhsan\nNIM 241011400885\nKelas 05TPLP023\n\n'
                    'Model GhostNet-100 dengan bounding box, 10 kelas kondisi daun tomat.'),
              ],
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (_pesan != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(_pesan!, style: const TextStyle(color: Colors.red)),
                  ),
                if (_sibuk) const Center(child: Padding(padding: EdgeInsets.all(32), child: CircularProgressIndicator())),
                if (!_sibuk && _hasil == null)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 48),
                    child: Column(
                      children: [
                        Icon(Icons.eco, size: 96, color: Colors.green),
                        SizedBox(height: 12),
                        Text('Ambil atau pilih foto satu daun tomat,\ndaun sebaiknya memenuhi bingkai dan terang.',
                            textAlign: TextAlign.center),
                      ],
                    ),
                  ),
                if (!_sibuk && _hasil != null) ..._tampilHasil(_hasil!),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  FilledButton.icon(
                    onPressed: _session == null || _sibuk ? null : () => _pindai(ImageSource.camera),
                    icon: const Icon(Icons.camera_alt),
                    label: const Text('Kamera'),
                  ),
                  const SizedBox(width: 12),
                  FilledButton.tonalIcon(
                    onPressed: _session == null || _sibuk ? null : () => _pindai(ImageSource.gallery),
                    icon: const Icon(Icons.photo),
                    label: const Text('Galeri'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _tampilHasil(Hasil h) {
    final idx = List<int>.generate(h.prob.length, (i) => i);
    idx.sort((a, b) => h.prob[b].compareTo(h.prob[a]));
    final top = idx.first;
    final namaKelas = _kelas[top];
    final info = infoPenyakit[namaKelas];
    final p = h.prob[top];
    final tingkat = _tingkat(p);
    final warna = tingkat == 0 ? Colors.green : (tingkat == 1 ? Colors.orange : Colors.red);
    final status = tingkat == 0
        ? 'YAKIN'
        : (tingkat == 1 ? 'CUKUP YAKIN, periksa ulang' : 'TIDAK YAKIN, ambil foto ulang');
    final judul = info?.nama ?? namaKelas;

    // bounding box dalam piksel foto asli
    final cx = h.box[0], cy = h.box[1], bw = h.box[2], bh = h.box[3];
    final x1 = _k01(cx - bw / 2) * h.lebar, y1 = _k01(cy - bh / 2) * h.tinggi;
    final x2 = _k01(cx + bw / 2) * h.lebar, y2 = _k01(cy + bh / 2) * h.tinggi;

    return [
      AspectRatio(
        aspectRatio: h.lebar / h.tinggi,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.file(h.file, fit: BoxFit.fill),
            CustomPaint(painter: _BoxPainter(h.box, '$judul ${(p * 100).toStringAsFixed(0)}%', warna)),
          ],
        ),
      ),
      const SizedBox(height: 12),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: warna, borderRadius: BorderRadius.circular(12)),
                child: Text(status, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ),
              const SizedBox(height: 10),
              Text(judul, style: Theme.of(context).textTheme.headlineSmall),
              if (info != null && info.latin != '-') Text(info.latin, style: const TextStyle(fontStyle: FontStyle.italic)),
              Text('Kelas model: $namaKelas'),
              const SizedBox(height: 6),
              Text('Keyakinan: ${(p * 100).toStringAsFixed(1)}%', style: const TextStyle(fontWeight: FontWeight.bold)),
              if (tingkat != 0)
                const Padding(
                  padding: EdgeInsets.only(top: 6),
                  child: Text(
                    'Model kurang yakin. Pastikan hanya satu daun tomat di foto, terang, tidak buram, lalu coba lagi. '
                    'Jangan jadikan hasil ini satu-satunya dasar keputusan.',
                  ),
                ),
              if (tingkat != 2 && p < 0.999 && idx.length > 1 && h.prob[idx[1]] > 0.15)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    'Kemungkinan lain: ${infoPenyakit[_kelas[idx[1]]]?.nama ?? _kelas[idx[1]]} '
                    '(${(h.prob[idx[1]] * 100).toStringAsFixed(0)}%).',
                  ),
                ),
            ],
          ),
        ),
      ),
      if (info != null)
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(info.sehat ? 'Kondisi daun' : 'Gejala umum', style: const TextStyle(fontWeight: FontWeight.bold)),
                Text(info.gejala),
                const SizedBox(height: 10),
                Text(info.sehat ? 'Saran' : 'Penanganan umum', style: const TextStyle(fontWeight: FontWeight.bold)),
                Text(info.penanganan),
              ],
            ),
          ),
        ),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Bounding box', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text('Foto asli: ${h.lebar} x ${h.tinggi} piksel'),
              Text('Sudut kiri atas (x1, y1): ${x1.round()}, ${y1.round()}'),
              Text('Sudut kanan bawah (x2, y2): ${x2.round()}, ${y2.round()}'),
              Text('Ukuran box: ${(x2 - x1).round()} x ${(y2 - y1).round()} piksel'),
              Text('Pusat (cx, cy): ${(cx * 100).toStringAsFixed(1)}%, ${(cy * 100).toStringAsFixed(1)}% dari foto'),
              Text('Lebar x tinggi: ${(bw * 100).toStringAsFixed(1)}% x ${(bh * 100).toStringAsFixed(1)}% dari foto'),
            ],
          ),
        ),
      ),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Probabilitas semua kelas', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              for (final i in idx)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${infoPenyakit[_kelas[i]]?.nama ?? _kelas[i]}: ${(h.prob[i] * 100).toStringAsFixed(1)}%'),
                      LinearProgressIndicator(value: h.prob[i].clamp(0.0, 1.0).toDouble()),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
      const Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: Text(
          'Hasil adalah perkiraan model dan bukan diagnosis. Informasi penanganan bersifat umum; '
          'konsultasikan dengan penyuluh pertanian sebelum mengambil tindakan. '
          'Model dilatih pada foto satu daun dengan latar polos, sehingga foto dengan latar ramai bisa kurang akurat.',
          style: TextStyle(fontSize: 12),
        ),
      ),
    ];
  }
}

class _BoxPainter extends CustomPainter {
  final List<double> b;
  final String label;
  final Color warna;
  _BoxPainter(this.b, this.label, this.warna);

  @override
  void paint(Canvas canvas, Size s) {
    final r = Rect.fromLTRB((b[0] - b[2] / 2) * s.width, (b[1] - b[3] / 2) * s.height,
        (b[0] + b[2] / 2) * s.width, (b[1] + b[3] / 2) * s.height);
    canvas.drawRect(
      r,
      Paint()
        ..color = warna
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    final tp = TextPainter(
      text: TextSpan(
        text: label,
        style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold),
      ),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: s.width);
    final atas = r.top - tp.height - 4 < 0 ? r.top + 2 : r.top - tp.height - 4;
    canvas.drawRect(Rect.fromLTWH(r.left, atas, tp.width + 8, tp.height + 4), Paint()..color = warna);
    tp.paint(canvas, Offset(r.left + 4, atas + 2));
  }

  @override
  bool shouldRepaint(_BoxPainter o) => o.b != b || o.label != label || o.warna != warna;
}
