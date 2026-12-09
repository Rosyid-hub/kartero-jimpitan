# Sistem Informasi Kas Jimpitan Kartero

Aplikasi web responsif untuk pencatatan jimpitan harian 44 rumah dan 28 petugas.

## Fitur versi awal
- Login anggota melalui Supabase Auth.
- Dashboard total pemasukan, pengeluaran, saldo, dan jumlah rumah.
- Input setoran harian per rumah.
- Pencegahan input ganda rumah yang sama pada tanggal yang sama (constraint database).
- Riwayat transaksi.
- Pencatatan pengeluaran oleh bendahara/admin.
- Laporan rentang tanggal dan ekspor CSV.
- Hak akses database melalui Row Level Security (RLS).

## Persiapan database (Supabase)
1. Buat project baru di https://supabase.com.
2. Buka SQL Editor, tempel seluruh isi `database.sql`, lalu jalankan.
3. Buka Project Settings > API, salin Project URL dan anon/public key.
4. Buka `index.html`, ganti:
   - `GANTI_DENGAN_SUPABASE_PROJECT_URL`
   - `GANTI_DENGAN_SUPABASE_ANON_KEY`
5. Buat akun anggota di Authentication > Users. Matikan public sign-up jika hanya admin yang boleh membuat akun.
6. Tambahkan profil setiap akun ke tabel `profiles` memakai UUID dari Authentication > Users. Gunakan role:
   - `petugas` untuk petugas pengambil jimpitan
   - `anggota` untuk anggota yang hanya melihat
   - `bendahara` untuk bendahara
   - `admin` untuk pengelola sistem
7. Masukkan nama rumah/alamat sebenarnya ke tabel `households`. Nomor rumah 1-44 sudah dibuat otomatis.

## Hosting gratis (contoh GitHub Pages)
1. Buat repository GitHub baru, misalnya `kas-jimpitan-kartero`.
2. Upload `index.html` ke root repository.
3. Buka Settings > Pages > Deploy from a branch > pilih `main` dan folder `/root`.
4. Setelah aktif, GitHub memberikan URL publik. Bagikan link itu ke anggota.

## Catatan penting sebelum dipakai
- Jangan pernah menaruh `service_role` key di file HTML. Hanya gunakan anon/public key.
- Aktifkan verifikasi email atau buat akun secara manual untuk mengendalikan akses.
- Nominal tetap belum dikunci otomatis di database versi awal ini. Nilainya perlu disepakati dan fitur validasi nominal standar perlu ditambahkan setelah nominal ditentukan.
- Setiap rumah hanya boleh memiliki satu transaksi pemasukan per tanggal. Jika ada pembetulan, bendahara dapat mengoreksi transaksi.
- Ekspor laporan versi awal berupa CSV yang dapat dibuka di Excel. PDF dan laporan cetak dapat ditambahkan pada iterasi berikutnya.
- Field pengaturan nominal di versi awal disimpan lokal pada perangkat, bukan pusat. Jangan jadikan sebagai acuan resmi sebelum dibuat pengaturan terpusat.

## Data yang perlu disiapkan
- Nama dan alamat 44 rumah.
- Nama 28 petugas.
- Nominal jimpitan tetap per rumah.
- Akun email masing-masing petugas/anggota atau keputusan penggunaan akun bersama (disarankan akun masing-masing).


## Penyempurnaan nominal tetap Rp500
- Nominal awal resmi disimpan di tabel `app_settings` dengan key `fixed_amount`.
- Form input petugas mengambil nominal dari database dan tidak bisa diedit oleh petugas.
- Trigger database menolak transaksi dengan nominal selain nominal resmi.
- Dashboard menampilkan jumlah rumah yang sudah dan belum tercatat pada hari ini.
- Bendahara/admin dapat mengubah nominal melalui menu Pengaturan; perubahan berlaku terpusat.
- Karena SQL sebelumnya mungkin sudah dijalankan, jalankan ulang hanya blok SQL tambahan mulai dari `-- Pengaturan pusat aplikasi` di bagian akhir `database.sql` jika tabel/policy belum ada. Jika menjalankan seluruh file ulang, kebijakan yang namanya sudah ada dapat menyebabkan error duplicate policy; gunakan project database baru atau jalankan blok tambahan saja.
