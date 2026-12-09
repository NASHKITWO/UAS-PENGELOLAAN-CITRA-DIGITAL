/// Informasi umum tiap kelas. Kunci = nama kelas pada classes.txt.
class Penyakit {
  final String nama;
  final String latin;
  final String gejala;
  final String penanganan;
  final bool sehat;
  const Penyakit(this.nama, this.latin, this.gejala, this.penanganan, {this.sehat = false});
}

const Map<String, Penyakit> infoPenyakit = {
  'bacterial_spot': Penyakit(
    'Bercak Bakteri',
    'Xanthomonas spp.',
    'Bercak kecil berair yang menjadi cokelat kehitaman, sering dikelilingi halo kuning. Dapat menyerang buah.',
    'Buang daun terinfeksi, hindari penyiraman dari atas, rotasi tanaman, pakai benih sehat. Bakterisida berbahan tembaga sesuai anjuran label.',
  ),
  'early_blight': Penyakit(
    'Hawar Daun Awal',
    'Alternaria solani',
    'Bercak cokelat bercincin konsentris seperti target, biasanya pada daun tua bagian bawah, sekitarnya menguning.',
    'Buang daun bawah yang sakit, beri mulsa, jaga jarak tanam, rotasi tanaman, fungisida sesuai anjuran label.',
  ),
  'healthy': Penyakit(
    'Daun Sehat',
    '-',
    'Tidak terlihat gejala penyakit pada daun ini.',
    'Lanjutkan perawatan rutin dan pantau tanaman secara berkala.',
    sehat: true,
  ),
  'late_blight': Penyakit(
    'Hawar Daun Akhir (Busuk Daun)',
    'Phytophthora infestans',
    'Bercak basah abu-hijau hingga cokelat kehitaman yang cepat meluas; saat lembap tampak lapisan putih di sisi bawah daun.',
    'Menyebar sangat cepat. Cabut dan musnahkan tanaman terinfeksi, kurangi kelembapan, segera gunakan fungisida sesuai anjuran label.',
  ),
  'leaf_mold': Penyakit(
    'Kapang Daun',
    'Passalora fulva',
    'Bercak kuning pucat di sisi atas daun, di sisi bawahnya terdapat lapisan kapang hijau zaitun hingga keunguan.',
    'Perbaiki sirkulasi udara dan turunkan kelembapan, buang daun sakit, fungisida sesuai anjuran label.',
  ),
  'mosaic_virus': Penyakit(
    'Virus Mosaik',
    'Tomato mosaic virus (ToMV)',
    'Pola belang hijau terang dan gelap pada daun, daun keriput atau berubah bentuk.',
    'Tidak ada obatnya. Cabut tanaman sakit, cuci tangan dan sterilkan alat, gunakan benih sehat atau varietas tahan.',
  ),
  'septoria_spot': Penyakit(
    'Bercak Daun Septoria',
    'Septoria lycopersici',
    'Banyak bercak bulat kecil berpusat abu-putih dengan tepi gelap, biasanya mulai dari daun bagian bawah.',
    'Buang daun sakit, hindari percikan air ke daun, rotasi tanaman, fungisida sesuai anjuran label.',
  ),
  'spotted_spider_mites': Penyakit(
    'Tungau Laba-laba',
    'Tetranychus urticae',
    'Bintik kuning halus pada daun yang tampak kusam atau keperunggu; kadang ada jaring halus di sisi bawah daun, terutama saat panas dan kering.',
    'Semprot air ke sisi bawah daun, gunakan sabun insektisida atau akarisida sesuai anjuran label, jaga kelembapan.',
  ),
  'target_spot': Penyakit(
    'Bercak Target',
    'Corynespora cassiicola',
    'Bercak cokelat dengan cincin konsentris, mirip hawar daun awal; dapat meluas ke batang dan buah.',
    'Jaga kebersihan kebun, perbaiki sirkulasi udara, buang daun sakit, fungisida sesuai anjuran label.',
  ),
  'yellow_leaf_curl': Penyakit(
    'Virus Keriting Kuning Daun',
    'Tomato yellow leaf curl virus (TYLCV)',
    'Daun menguning dan mengeriting ke atas, tanaman kerdil. Ditularkan oleh kutu kebul.',
    'Kendalikan kutu kebul (mulsa perak, perangkap kuning), cabut tanaman sakit, gunakan varietas toleran.',
  ),
};
