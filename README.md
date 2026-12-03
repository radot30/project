# Waroeng Simulator (Godot 4.3 + GitHub Actions Android APK)

Proyek game simulasi warung kelontong Indonesia berbasis **Godot 4.3 (GL Compatibility)** yang siap dibuka di Godot Editor dan otomatis dibuild menjadi **Android APK** melalui **GitHub Actions**.

## Fitur Utama
- **Auto Melayani Pembeli (Toggle ON/OFF di Menu):** Tersedia di Menu & Pengaturan (baik dari Menu Utama maupun saat bermain) lengkap dengan mode kecepatan Normal/Cepat, status indikator live di HUD (`🤖 AUTO: ON/OFF`), dan penyimpanan otomatis.
- **Antrean Pembeli Acak & Kasir Uang Pas:** Pembeli khas warung datang bergantian dengan 1–3 pesanan acak dan membayar langsung dengan uang pas tanpa perlu hitung kembalian.
- **Manajemen Stok, Harga & Kulakan Grosir:** 10 produk warung kelontong Indonesia (Indomie, Kopi, Teh Botol, Beras, Minyak, Gula, Telur, Kerupuk, Galon, Gas LPG) dengan belanja grosir (`+5`, `+10`, `Penuh`) serta pengaturan harga jual.
- **Buku Kas & Laba Harian:** Perhitungan omzet, HPP barang terjual, belanja kulakan, sewa & listrik harian, laba bersih harian, riwayat harian, dan catatan transaksi terbaru.
- **Upgrade Warung, Penjaga, Cuaca, Misi & Ulasan:** Pilih 4 penjaga warung dengan bonus berbeda, 5 upgrade fasilitas (Etalase Kaca, Kipas Angin, Stand QRIS, Spanduk Neon, Kanopi Anti Hujan), cuaca dinamis, kopi energi, misi harian, dan ulasan pelanggan.
- **Save/Load Otomatis:** Progres dan pengaturan tersimpan otomatis di `user://waroeng_save.json`.

## Cara Build APK Otomatis di GitHub Actions
1. Ekstrak seluruh isi ZIP ini ke root repositori GitHub kamu (pastikan folder `.github/workflows/build-android-apk.yml` dan `project.godot` berada di root repo).
2. Push ke branch `main` atau `master`:
   ```bash
   git add .
   git commit -m "Initial Waroeng Simulator Godot 4 project"
   git push origin main
   ```
3. Buka tab **Actions** di GitHub → pilih workflow **Build Android APK (Godot 4.3)** → tunggu selesai (±1–2 menit).
4. Unduh file **`waroeng-simulator-apk`** pada bagian **Artifacts**, ekstrak, lalu install `waroeng-simulator.apk` di HP Android.

### Opsional: Release Signing Keystore
Secara default workflow langsung membuat **Debug APK** siap install tanpa konfigurasi tambahan. Jika ingin build **Release APK** bertanda tangan sendiri, tambahkan 3 GitHub Secrets di `Settings → Secrets and variables → Actions`:
- `ANDROID_KEYSTORE_BASE64`: isi file `.keystore` yang di-encode Base64.
- `ANDROID_KEYSTORE_ALIAS`: alias key.
- `ANDROID_KEYSTORE_PASSWORD`: password keystore & key.
