# Arabia Quest — Academic Adventure Platform

**Learn. Explore. Master.**

Arabia Quest adalah aplikasi pembelajaran Bahasa Arab berbasis petualangan akademik untuk kelas 7–12 (MTs/SMP dan MA/SMA). Desain menggunakan dashboard 2D sebagai tampilan awal, tema deep navy–purple–gold, ilustrasi objek belajar orisinal berbasis CSS, serta peta 3D opsional.

> **Status penting:** paket ini adalah prototype aplikasi yang dapat dicoba dan dikembangkan. Bukan produk produksi yang sudah diaudit. Materi yang disertakan berstatus **DRAF, BELUM DIPERIKSA GURU**. Materi belum boleh diklaim sesuai CP resmi sampai dicocokkan dengan dokumen SK Dirjen Pendis No. 9941/2025, CP BSKAP 046/H/KR/2025 Fase F, modul ajar, dan persetujuan guru.

## Yang tersedia di paket ini

### Aplikasi siswa
- Dashboard dark navy, aksen ungu dan kuning; tanpa ilustrasi manusia AI dan tanpa tema kerajaan.
- Navigasi: Beranda, Jelajah Dunia, Misi Saya, Koleksi Kosakata, Pencapaian, Progres Belajar, Review Zone, Profil, dan Privasi.
- Pemilih kelas 7–12. Materi playable saat ini dibatasi pada prototype kelas 7; kelas lain menampilkan pemberitahuan agar tidak salah menganggap materi kelas 7 sebagai materi kelas lain.
- Tujuh dunia: Istima', Qira'ah, Kitabah, Kalam, Nahwu, Sharaf, dan Mufradat. Dua dunia pertama memiliki prototype misi; lima lainnya berlabel Segera Hadir.
- Peta 2D sebagai default dan peta 3D interaktif berbasis React Three Fiber sebagai opsi.
- Placement check singkat sebagai rekomendasi awal, bukan penetapan kelas atau asesmen terstandar.
- XP, koin, bintang, level, pencapaian, target belajar harian, progres, dan streak yang tidak memberi hukuman.
- Review Zone: soal yang salah ditampilkan kembali dan dapat dijawab ulang.
- Profil, nama panggilan, pilihan avatar, gabung kelas dengan kode.
- Kebijakan privasi draf dan permintaan penghapusan akun melalui Edge Function.

### Prototype materi kelas 7
- Qira'ah: 3 misi, masing-masing 10 soal.
- Istima': 3 misi, masing-masing 10 soal.
- Misi terdiri dari cerita/konteks, kosakata, audio/teks, evaluasi, dan pembahasan.
- Misi berikutnya terkunci sampai misi sebelumnya lulus dengan nilai minimal 70. Pengulangan tidak dibatasi.
- Semua materi prototype diberi status draf sampai guru memeriksa dan menerbitkannya.
- Teks Arab memakai Noto Naskh Arabic dan RTL. TTS hanya audio cadangan yang diberi label.

### Istima' dan audio
- Tidak ada rekaman suara siswa.
- Guru dapat mengunggah MP3 melalui Teacher Center.
- Audio yang diunggah berstatus belum disetujui sampai guru melakukan pemeriksaan dan persetujuan.
- Siswa hanya dapat mengambil audio yang telah disetujui.
- Transkrip Istima' disembunyikan secara default dan dapat dibuka melalui opsi aksesibilitas.
- Belum ada file rekaman manusia yang disertakan dalam ZIP; guru harus menyediakan rekaman yang sah dan sesuai materi.

### Teacher Center
- Membuat kelas dan kode kelas.
- Melihat siswa yang bergabung di kelas milik guru.
- Ringkasan aktivitas dan nilai dari data kelas yang diizinkan RLS.
- Analisis item yang sering salah (berdasarkan percobaan yang tersimpan).
- Menugaskan misi ke kelas.
- Ekspor rekap CSV.
- Mengedit JSON materi, meninjau, dan menerbitkan materi.
- Mengunggah dan menyetujui audio Istima'.
- Role guru tidak dapat dipilih saat pendaftaran; hanya admin yang boleh menaikkan role.

### Keamanan Supabase
- Google OAuth saja untuk login akun.
- Trigger database membuat profil baru dengan role `student`.
- Row Level Security untuk profil, kelas, keanggotaan, progres, percobaan, review, materi, tugas, dan audio.
- Siswa bergabung menggunakan RPC `join_class_by_code` agar tidak perlu membaca seluruh data kelas.
- Penilaian dan pemberian XP dilakukan melalui RPC server-side `submit_mission_attempt`; skor/XP tidak dipercaya dari browser.
- Teacher hanya dapat membaca data siswa/hasil dari kelas yang dia miliki.
- Bucket audio privat; hanya audio yang disetujui yang dapat dibaca siswa.
- Penghapusan akun memakai Supabase Edge Function server-side. Service-role key tidak pernah dimasukkan ke frontend.

## Batasan yang masih perlu diselesaikan sebelum rilis publik

1. Konten lengkap untuk kelas 8–12 dan lima dunia selain Qira'ah/Istima' belum dibuat. Saat ini hanya kerangka tema kelas 7–12 yang tersedia.
2. Dokumen CP resmi dan modul ajar belum diberikan, sehingga validasi kurikulum belum dapat dilakukan.
3. Rekaman manusia untuk Istima' belum disertakan; guru harus mengunggahnya.
4. Final Challenge 15 soal, placement test terstandar, dan sistem penilaian produktif Kalam/Kitabah belum dibangun sebagai paket penuh.
5. Belum dilakukan audit keamanan independen, uji beban, uji aksesibilitas formal, atau uji lintas-browser produksi.
6. Kebijakan privasi masih draf dan perlu dilengkapi identitas pengelola, kontak privasi, retensi, serta peninjauan hukum.
7. Build produksi perlu dijalankan setelah dependensi terpasang di GitHub/Vercel. Lingkungan pembuatan paket ini tidak berhasil mengakses npm registry, sehingga build Vite penuh tidak dapat diklaim sudah lolos. Pemeriksaan sintaks JSX dan validitas JSON dilakukan secara lokal.

---

# A. Cara paling mudah mengimpor ke GitHub melalui browser

1. Unduh ZIP Arabia Quest dan ekstrak di komputer.
2. Buka GitHub dan buat repository baru bernama `arabia-quest`.
3. Pada repository, pilih **Add file → Upload files**.
4. Buka folder hasil ekstrak, pilih seluruh isi folder `arabia-quest` (termasuk `src`, `supabase`, `package.json`, `index.html`, `vercel.json`, README, dan `.env.example`), lalu seret ke halaman upload GitHub.
5. Pastikan file `.env` yang berisi secret pribadi tidak ikut diunggah. Yang boleh diunggah hanya `.env.example`.
6. Klik **Commit changes**.

Alternatifnya, gunakan GitHub Desktop untuk mengunggah folder proyek sebagai repository.

# B. Deploy ke Vercel

1. Login ke Vercel.
2. Pilih **Add New → Project**.
3. Import repository `arabia-quest` dari GitHub.
4. Vercel akan mendeteksi Vite. Pastikan pengaturan:
   - Framework: Vite
   - Build command: `npm run build`
   - Output directory: `dist`
   - Root directory: `./`
5. Jika Supabase belum disiapkan, aplikasi tetap dapat dibuka dalam mode demo lokal/browser. Google login dan penyimpanan cloud belum aktif.
6. Jika Supabase sudah siap, tambahkan Environment Variables di Vercel:
   - `VITE_SUPABASE_URL`
   - `VITE_SUPABASE_ANON_KEY`
7. Klik Deploy. Vercel memberikan alamat `*.vercel.app` setelah deployment berhasil.
8. Setiap commit/push ke branch production akan memicu deployment baru.

Dokumentasi: https://vercel.com/docs/git dan https://vite.dev/guide/static-deploy

# C. Menyiapkan Supabase

1. Buat proyek di https://supabase.com.
2. Buka **Project Settings → API** dan salin Project URL serta publishable/anon key.
3. Untuk pengembangan lokal, salin `.env.example` menjadi `.env` dan isi:

```env
VITE_SUPABASE_URL=https://YOUR_PROJECT.supabase.co
VITE_SUPABASE_ANON_KEY=YOUR_SUPABASE_PUBLISHABLE_OR_ANON_KEY
```

4. Di Supabase **SQL Editor**, jalankan berurutan:
   - `supabase/migrations/001_initial_schema.sql`
   - `supabase/migrations/002_class_join_teacher_access.sql`
   - `supabase/migrations/003_seed_prototype_missions.sql`
   - `supabase/migrations/004_server_scored_attempts.sql`
   - `supabase/migrations/005_profile_avatar.sql`
5. Jangan pernah memasukkan `service_role` key ke file `VITE_*`, source code, GitHub, atau browser.

## Google OAuth

1. Buka https://console.cloud.google.com/ dan pilih/buat project.
2. Konfigurasikan OAuth consent screen, nama aplikasi, dan email kontak.
3. Buat OAuth Client ID bertipe **Web application**.
4. Di Supabase → Authentication → Providers → Google, aktifkan Google dan masukkan Client ID serta Client Secret.
5. Salin **Callback URL** yang ditampilkan oleh Supabase.
6. Masukkan Callback URL tersebut sebagai **Authorized redirect URI** pada Google Cloud OAuth Client.
7. Di Supabase → Authentication → URL Configuration:
   - Site URL: domain Vercel produksi, misalnya `https://nama-proyek.vercel.app`.
   - Redirect URLs: tambahkan domain produksi dan domain preview yang diperlukan, serta `http://localhost:5173/**` untuk pengembangan lokal.
8. Pastikan pendaftaran pengguna diizinkan (Google sign-in membuat akun baru secara otomatis). Role awal akan selalu `student` melalui trigger database.
9. Setelah deployment, uji login, logout, refresh session, dan redirect OAuth.

## Memberikan role guru (oleh admin saja)

Jalankan melalui Supabase SQL Editor sebagai pengelola proyek, setelah memastikan alamat email benar:

```sql
update public.profiles
set role = 'teacher'
where email = 'email-guru@example.com';
```

Jangan menyediakan pilihan role guru pada halaman registrasi. Jangan memberi role admin kepada akun yang tidak berwenang.

## Deploy Edge Function untuk hapus akun

Dari lingkungan yang memiliki Supabase CLI:

```bash
supabase functions deploy delete-account
```

Pastikan Edge Function mempunyai secret `SUPABASE_URL` dan `SUPABASE_SERVICE_ROLE_KEY` melalui pengaturan secret Supabase. Service-role key hanya berada di lingkungan server/Edge Function.

## Menjalankan secara lokal (opsional)

Node.js LTS diperlukan hanya jika ingin menjalankan/build proyek di komputer sendiri. Untuk alur GitHub → Vercel, Vercel menjalankan proses instalasi dan build.

```bash
npm install
npm run dev
```

Buka URL lokal yang ditampilkan Vite. Untuk memeriksa build:

```bash
npm run build
npm run preview
```

## Struktur proyek

```text
arabia-quest/
├── index.html
├── package.json
├── vercel.json
├── .env.example
├── README.md
├── src/
│   ├── App.jsx
│   ├── main.jsx
│   ├── styles.css
│   ├── components/WorldMap3D.jsx
│   ├── data/
│   │   ├── worlds.js
│   │   ├── curriculum.js
│   │   ├── missions.js
│   │   ├── qiraah-grade-7.json
│   │   └── istima-grade-7.json
│   └── lib/supabase.js
└── supabase/
    ├── migrations/
    └── functions/delete-account/index.ts
```

## Catatan kurikulum

Peta tema kelas 7–12 di `src/data/curriculum.js` adalah rancangan awal. Jangan menyebutnya sebagai isi CP resmi. Sebelum materi dipublikasikan, guru perlu memeriksa tujuan pembelajaran, urutan kompetensi, kosakata, teks, tingkat kompleksitas, kunci jawaban, dan pembahasan terhadap dokumen CP/modul ajar yang berlaku.
