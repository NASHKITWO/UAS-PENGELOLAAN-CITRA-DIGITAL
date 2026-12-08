import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:onnxruntime/onnxruntime.dart';

void main() => runApp(const MaterialApp(home: Home()));

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  static const size = 224; // sama dengan ukuran training
  OrtSession? _session;
  List<String> _classes = [];
  File? _file;
  String _hasil = 'Pilih foto daun tomat';
  List<double>? _box; // cx, cy, w, h (0..1)

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    OrtEnv.instance.init();
    final raw = await rootBundle.load('assets/model.onnx');
    _session = OrtSession.fromBuffer(raw.buffer.asUint8List(), OrtSessionOptions());
    _classes = (await rootBundle.loadString('assets/classes.txt')).trim().split('\n');
    setState(() {});
  }

  Future<void> _pick(ImageSource src) async {
    final x = await ImagePicker().pickImage(source: src);
    if (x == null || _session == null) return;
    final bytes = await x.readAsBytes();
    final decoded = img.decodeImage(bytes);
    if (decoded == null) {
      setState(() => _hasil = 'Gambar tidak dapat dibaca');
      return;
    }
    // bicubic = sama dengan resize saat training (PIL BICUBIC); bakeOrientation = putar foto kamera sesuai EXIF
    final im = img.copyResize(img.bakeOrientation(decoded),
        width: size, height: size, interpolation: img.Interpolation.cubic);
    // NCHW, piksel RGB 0..255 (normalisasi sudah ada di dalam model)
    final data = Float32List(3 * size * size);
    for (var y = 0; y < size; y++) {
      for (var xx = 0; xx < size; xx++) {
        final p = im.getPixel(xx, y);
        final i = y * size + xx;
        data[i] = p.r.toDouble();
        data[size * size + i] = p.g.toDouble();
        data[2 * size * size + i] = p.b.toDouble();
      }
    }
    final input = OrtValueTensor.createTensorWithDataList(data, [1, 3, size, size]);
    final out = _session!.run(OrtRunOptions(), {'input': input});
    final cls = (out[0]!.value as List)[0] as List;
    final box = ((out[1]!.value as List)[0] as List).map((e) => (e as num).toDouble()).toList();
    input.release();
    for (final o in out) {
      o?.release();
    }
    var best = 0;
    for (var i = 1; i < cls.length; i++) {
      if ((cls[i] as num) > (cls[best] as num)) best = i;
    }
    setState(() {
      _file = File(x.path);
      _box = box;
      _hasil = _classes[best].replaceAll('_', ' ');
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Deteksi Daun Tomat'), actions: [
        IconButton(
            icon: const Icon(Icons.info_outline),
            onPressed: () => showAboutDialog(
                context: context,
                applicationName: 'Deteksi Daun Tomat',
                children: const [
                  Text('UAS Pengelolaan Citra Digital\nMuhammad Ikhsan\nNIM 241011400885\nKelas 05TPLP023')
                ])),
      ]),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          Expanded(
            child: _file == null
                ? const Center(child: Icon(Icons.eco, size: 96))
                : LayoutBuilder(builder: (_, c) => Stack(fit: StackFit.expand, children: [
                    Image.file(_file!, fit: BoxFit.fill),
                    if (_box != null) CustomPaint(painter: _BoxPainter(_box!)),
                  ])),
          ),
          const SizedBox(height: 12),
          Text(_hasil, style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 12),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            FilledButton.icon(
                onPressed: () => _pick(ImageSource.camera),
                icon: const Icon(Icons.camera_alt),
                label: const Text('Kamera')),
            const SizedBox(width: 12),
            FilledButton.tonalIcon(
                onPressed: () => _pick(ImageSource.gallery),
                icon: const Icon(Icons.photo),
                label: const Text('Galeri')),
          ]),
        ]),
      ),
    );
  }
}

class _BoxPainter extends CustomPainter {
  final List<double> b;
  _BoxPainter(this.b);
  @override
  void paint(Canvas canvas, Size s) {
    final r = Rect.fromLTRB((b[0] - b[2] / 2) * s.width, (b[1] - b[3] / 2) * s.height,
        (b[0] + b[2] / 2) * s.width, (b[1] + b[3] / 2) * s.height);
    canvas.drawRect(
        r,
        Paint()
          ..color = Colors.greenAccent
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3);
  }

  @override
  bool shouldRepaint(_BoxPainter o) => o.b != b;
}
