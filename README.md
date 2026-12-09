# Deteksi Penyakit Daun Tomat (GhostNet + ONNX)

**UAS Pengelolaan Citra Digital**
Muhammad Ikhsan | NIM 241011400885 | Kelas 05TPLP023

Aplikasi Android **Muhammad Ikhsan Tomat** (Flutter): memindai daun tomat dan menampilkan penyakit, tingkat keyakinan, bounding box beserta koordinatnya, probabilitas 10 kelas, serta gejala dan penanganan umum.
Model GhostNet-100 dilatih pada dataset `tomato-4` (701 train, 200 valid, 100 test) lalu diekspor ke ONNX.

Kelas: bacterial_spot, early_blight, healthy, late_blight, leaf_mold, mosaic_virus, septoria_spot, spotted_spider_mites, target_spot, yellow_leaf_curl.


## Hasil (data uji 100 gambar; GhostNet-100 pretrained ImageNet, 100 epoch, model epoch 77, TTA 4 tampilan + kalibrasi)
Akurasi **96,0%** (96 dari 100), macro F1 0,952, rata-rata IoU box **0,918** (IoU > 0,75 pada 100% gambar).
Menurut tingkat keyakinan: YAKIN 92 gambar dengan akurasi 98,9%; CUKUP YAKIN 8 gambar dengan akurasi 62,5% (aplikasi meminta periksa ulang); tidak ada gambar uji di tingkat TIDAK YAKIN.
Kesalahan hanya pada bacterial_spot (recall 70%) dan septoria_spot (88%). Grafik lengkap ada di `hasil/`.
Batas: model hanya mengenal 10 kelas dan dilatih pada foto satu daun berlatar polos; foto lain tetap diberi satu kelas, ditandai lewat status keyakinan.

## Isi repo
| Path | Fungsi |
|---|---|
| `notebook/tomato_ghostnet.ipynb` | Notebook Colab: pengolahan dataset, training 100 epoch, evaluasi, grafik, ekspor ONNX |
| `lib/main.dart`, `pubspec.yaml` | Kode aplikasi Flutter |
| `assets/model.onnx` | Model yang dipakai aplikasi (hasil run di atas) |
| `assets/kalibrasi.json` | Suhu kalibrasi dan ambang keyakinan yang dibaca aplikasi |
| `hasil/` | Gambar dan metrik hasil evaluasi |
| `.github/workflows/build.yml` | Membangun APK otomatis di GitHub Actions |

## Langkah
1. Jalankan `notebook/tomato_ghostnet.ipynb` di Colab (GPU). Unduh `model.onnx` dan `hasil_uas.zip` (kurva, matriks konfusi, akurasi, contoh prediksi).
2. Timpa `assets/model.onnx` dengan `model.onnx` dari notebook, lalu commit dan push.
3. Tab **Actions** > **Build APK** (jalan otomatis setiap push). Unduh `Muhammad Ikhsan Tomat.apk` dari **Artifacts** (`Muhammad-Ikhsan-Tomat`).

Antarmuka model: input `input` 1x3x224x224 piksel RGB 0..255 (normalisasi sudah di dalam model); output `cls` (10 logit) dan `box` (cx, cy, w, h pada skala 0..1).
