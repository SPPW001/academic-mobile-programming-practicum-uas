# TaniAir

TaniAir adalah aplikasi Flutter untuk membantu membaca kondisi lahan dan memberikan indikator penyiraman berdasarkan data cuaca.

## Identitas

- Nama: Setyo Pratama Putra Wibowo
- NIM: 240605110090
- Mata Kuliah: Mobile Programming

## Fitur

- Deteksi lokasi GPS saat aplikasi dibuka (dengan izin pengguna) dan pencarian lokasi manual berdasarkan nama daerah.
- Data cuaca dan kondisi lahan dari Open-Meteo.
- Indikator penyiraman berdasarkan kelembapan tanah, hujan, dan ET₀.
- Prakiraan kondisi beberapa jam ke depan.
- Navigasi atas antara **Rekomendasi Air** dan **Rekomendasi Tanaman**, menggunakan route terpisah.
- Top 3 rekomendasi awal dari 10 kandidat tanaman umum berdasarkan kondisi cuaca lokasi, diperbarui melalui CropGraph.
- Pencarian tanaman menggunakan CropGraph API.
- Perbandingan profil tanaman dengan kondisi cuaca TaniAir.
- Data cadangan lokal untuk beberapa tanaman umum jika CropGraph tidak dapat diakses.

## Sumber Data

- Open-Meteo: data cuaca dan geocoding.
- CropGraph: data tanaman, kategori, musim, konteks tanam, estimasi panen, serta relasi tanaman.

Kedua sumber yang digunakan aplikasi tidak memerlukan API key untuk penggunaan fitur yang diimplementasikan pada project ini.

## Menjalankan Aplikasi

Pastikan Flutter dan Android SDK sudah terpasang, kemudian jalankan:

```bash
flutter pub get
flutter run
```

Tidak diperlukan file `.env`, API key, atau konfigurasi tambahan. Izinkan akses lokasi saat pertama kali membuka aplikasi untuk menggunakan GPS; pencarian manual tetap tersedia. Koneksi internet diperlukan untuk mendapatkan kondisi cuaca Open-Meteo.

## Catatan

Nilai kecocokan tanaman dan rekomendasi penyiraman pada TaniAir merupakan indikator sederhana untuk kebutuhan prototipe akademik. Hasil aplikasi bukan pengganti pengukuran lapangan atau rekomendasi agronomi profesional.
