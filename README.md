# MACSUS APP 💻

Aplikasi Manajemen Servis Laptop — Vanilla JS + Supabase + Netlify

---

## 📁 Struktur File

```
macsus-app/
├── index.html          ← Portal Pelanggan (cek status)
├── detail.html         ← Halaman detail servis (untuk pelanggan)
├── admin.html          ← Dashboard Admin
├── admin-form.html     ← Form tambah/edit order
├── css/main.css        ← Stylesheet utama
├── js/config.js        ← Konfigurasi Supabase & utilitas
├── schema.sql          ← Skema database Supabase
├── netlify.toml        ← Konfigurasi Netlify
└── README.md
```

---

## 🚀 Setup (Langkah demi Langkah)

### 1. Supabase — Buat Database

1. Buka [supabase.com](https://supabase.com) dan login
2. Masuk ke project Anda
3. Klik **SQL Editor** di sidebar
4. Paste seluruh isi `schema.sql` dan jalankan (Run / Ctrl+Enter)

### 2. Supabase — Buat Storage Bucket

1. Di Supabase, klik **Storage** di sidebar
2. Klik **New Bucket**
3. Nama: `service-photos`
4. Centang **Public bucket**
5. Klik **Save**
6. Masuk ke bucket `service-photos` → **Policies** → **New policy** → pilih **Full access** untuk `anon` role

### 3. Deploy ke Netlify

**Opsi A — Via Netlify CLI:**
```bash
npm install -g netlify-cli
cd macsus-app
netlify deploy --prod
```

**Opsi B — Via GitHub:**
1. Push folder ini ke GitHub repository
2. Buka [netlify.com](https://netlify.com) → **Add new site** → **Import from Git**
3. Pilih repository, biarkan build settings default (no build command)
4. Set **Publish directory** ke `.` (titik)
5. Deploy!

---

## 🔐 Admin Access

- URL Admin: `https://your-site.netlify.app/admin.html`
- Password default: **`macsus2026`**

> ⚠️ **Ganti password** di `js/config.js` pada baris:
> ```javascript
> const ADMIN_PASSWORD = 'macsus2026';
> ```

---

## 🔗 Link Servis untuk Pelanggan

Setiap order punya link unik yang bisa dikirim ke pelanggan via WhatsApp:
```
https://your-site.netlify.app/detail.html?id=M26001
```

Atau pelanggan bisa cek sendiri di halaman utama dengan memasukkan ID mereka.

---

## ✨ Fitur

### Portal Pelanggan (index.html)
- Cari status servis by Customer ID
- Preview status + info ringkas
- Link langsung ke detail lengkap

### Detail Servis (detail.html)
- Status servis real-time
- Info device, tanggal, biaya
- Problem & solusi/layanan
- Data kelengkapan hardware
- Hasil inspeksi awal & akhir
- Foto dokumentasi (lightbox)
- Riwayat perubahan status
- Tombol WA ke teknisi

### Admin Dashboard (admin.html)
- Stats: total, pending, proses, selesai, gagal
- Tabel semua order + search & filter status
- Aksi: lihat, edit, hapus

### Admin Form (admin-form.html)
- Input semua data lengkap (sesuai format report)
- Auto-generate Customer ID (M26XXX)
- Dynamic add/remove problem & solusi
- Form kelengkapan (RAM, HDD, SSD, baterai, charger)
- Inspeksi awal & akhir (toggle: No Check / OK / Rusak / Perhatian)
- Upload foto (drag & drop + klik)
- Rekam riwayat status otomatis

---

## 📌 Customer ID Format

Format: `M` + 2 digit tahun + 3 digit urut
- Contoh: M26001, M26002, ..., M26019

Auto-generated saat buat order baru.

---

## 🛠️ Tools yang Digunakan

- **Frontend**: Vanilla HTML, CSS, JavaScript
- **Database**: Supabase (PostgreSQL)
- **Storage**: Supabase Storage
- **Hosting**: Netlify
- **Editor**: VS Code
