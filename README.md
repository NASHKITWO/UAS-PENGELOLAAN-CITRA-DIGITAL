# Deteksi Penyakit Daun Tomat (GhostNet + ONNX)

**UAS Pengelolaan Citra Digital**
Muhammad Ikhsan | NIM 241011400885 | Kelas 05TPLP023

Aplikasi Android (Flutter) yang mengenali 10 kondisi daun tomat dan menggambar bounding box pada daun.
Model GhostNet-100 dilatih pada dataset `tomato-4` (701 train, 200 valid, 100 test) lalu diekspor ke ONNX.

Kelas: bacterial_spot, early_blight, healthy, late_blight, leaf_mold, mosaic_virus, septoria_spot, spotted_spider_mites, target_spot, yellow_leaf_curl.


## Hasil (data uji, 100 gambar; GhostNet-100 pretrained ImageNet, 100 epoch, model epoch 83)
Akurasi **93,0%** (93 dari 100), macro F1 0,911, rata-rata IoU box **0,905** (IoU > 0,5 pada 100% gambar). Grafik lengkap ada di folder `hasil/`:
kurva training, matriks konfusi, akurasi per kelas, distribusi IoU, contoh prediksi benar dan salah.
Kelas terlemah: bacterial_spot (recall 60%) dan septoria_spot (75%), keduanya mirip penyakit berbercak lain.

## Isi repo
| Path | Fungsi |
|---|---|
| `notebook/tomato_ghostnet.ipynb` | Notebook Colab: pengolahan dataset, training 100 epoch, evaluasi, grafik, ekspor ONNX |
| `lib/main.dart`, `pubspec.yaml` | Kode aplikasi Flutter |
| `assets/model.onnx` | Model yang dipakai aplikasi (hasil run 100 epoch di atas; boleh diganti dengan hasil notebook Anda) |
| `hasil/` | Gambar dan metrik hasil evaluasi |
| `.github/workflows/build.yml` | Membangun APK otomatis di GitHub Actions |

## Langkah
1. Jalankan `notebook/tomato_ghostnet.ipynb` di Colab (GPU). Unduh `model.onnx` dan `hasil_uas.zip` (kurva, matriks konfusi, akurasi, contoh prediksi).
2. Timpa `assets/model.onnx` dengan `model.onnx` dari notebook, lalu commit dan push.
3. Tab **Actions** > **Build APK** (jalan otomatis setiap push). Unduh `app-release.apk` dari **Artifacts**.

Antarmuka model: input `input` 1x3x224x224 piksel RGB 0..255 (normalisasi sudah di dalam model); output `cls` (10 logit) dan `box` (cx, cy, w, h pada skala 0..1).
