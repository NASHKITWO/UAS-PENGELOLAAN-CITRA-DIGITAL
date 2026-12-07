# Deteksi Penyakit Daun Tomat (GhostNet + ONNX)

**UAS Pengelolaan Citra Digital**
Muhammad Ikhsan | NIM 241011400885 | Kelas 05TPLP023

Aplikasi Android (Flutter) yang mengenali 10 kelas kondisi daun tomat dan menggambar bounding box pada daun.
Model: GhostNet-100, dilatih 100 epoch pada dataset `tomato-4` (701 train, 200 valid, 100 test), diekspor ke ONNX.

Kelas: bacterial_spot, early_blight, healthy, late_blight, leaf_mold, mosaic_virus, septoria_spot, spotted_spider_mites, target_spot, yellow_leaf_curl.

## Hasil (data test, 100 gambar)
Akurasi kelas 73%, rata-rata IoU box 0,86 (model epoch 79, dilatih dari nol tanpa bobot pretrained).

## Build APK
1. Unggah seluruh isi repo ini ke GitHub (termasuk folder `.github`).
2. Tab **Actions** > **Build APK** > Run workflow.
3. Unduh `app-release.apk` dari Artifacts.

Untuk mengganti model: timpa `assets/model.onnx` (input `input` 1x3x224x224 piksel RGB 0..255; output `cls` dan `box` cx,cy,w,h 0..1).
