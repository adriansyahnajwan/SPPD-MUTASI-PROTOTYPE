# Prototipe Digitalisasi SPPD Mutasi (JM-Click)

## Tujuan
Prototipe konsep (web, tampilan laptop) untuk digitalisasi SPPD Mutasi dan Tiket Pulang Pergi di JM-Click (Jasa Marga). Dipakai untuk demo konsep ke atasan dan tim IT, bukan aplikasi produksi. Di-hosting di GitHub Pages: https://adriansyahnajwan.github.io/SPPD-MUTASI-PROTOTYPE/ (nama file wajib `index.html`).

## Aktor (lane flowchart)
1. Karyawan: pemohon SPPD Mutasi & Tiket PP (SUDAH)
2. System: notifikasi, validasi, baca KK, nomor otomatis, ubah status
3. HCS: HCIS (SUDAH), Office Administration/OAD (SUDAH), PFA/Procurement & Fixed Asset (SUDAH). Dept Head HCIS & Group Head tidak punya halaman: approval disimulasikan dengan tombol (Dept Head di halaman HCIS, Group Head di halaman OAD)
4. Accounting & Tax (ATA): BELUM (akun sudah ada, halaman belum)

## Login & role
Satu halaman login, pilih role dengan 4 tombol singkat dalam satu baris, ukuran sama: "Karyawan", "HCIS", "OAD", "PFA" (tanpa kepanjangan). Kepanjangan role (Human Capital Information System / Office Administration / Procurement & Fixed Asset) tampil di topbar setelah login, di bawah nama dan jabatan; chip di sebelah logo tetap singkatan. Pengguna cukup mengisi NPP (5 digit angka) + password; tidak ada email di tampilan. Semua akun demo memakai password demo yang terisi otomatis di halaman login. Role dari tabel `akun` harus cocok dengan pilihan, dan unit kerja (karyawan.unit) harus sesuai: karyawan → halaman karyawan; hcis / dept_head_hcis / group_head (unit Human Capital Services) → HCIS; oad (Office Administration) → OAD; pfa (Procurement & Fixed Asset) → PFA; ata belum punya halaman. Salah pilih → pesan "Pilih … untuk masuk".
- Karyawan: Budi Santoso, NPP 10234 (default di halaman login); Teguh Wicaksono, NPP 12408 (BOD-1, ketik NPP manual)
- HCIS: Dewi Lestari, NPP 20117
- OAD: Rudi Hartono, NPP 30045
- PFA: Andi Prasetyo, NPP 50021 (karyawan dummy)
Tombol "Keluar" ada di semua topbar.

## Halaman karyawan
Beranda → sidebar "Travel Management" (bisa dilipat) → SPPD Mutasi, Tiket PP, Benefit, Panduan, Referensi (SK Mutasi & Keputusan Direksi), Master Data (menyusul).
- SPPD Mutasi: tabel riwayat (Tanggal Efektif, Jabatan/Unit Sebelum, Jabatan/Unit Setelah, Status, Action) + filter teks/status/tahun.
- Form 4 langkah: Data Mutasi (dari SK, read-only, jarak jalur darat) → Dokumen → Keluarga (Ya: ambil dari KK; Tidak: tetap submit, lalu berhak Tiket PP) → Review → nomor SPPD-MTS-YYYY-NNNNN.
- Langkah Dokumen: SK Mutasi (sk_mutasi.file_sk) dan Kartu Keluarga (karyawan.file_kk) terlampir otomatis sebagai kartu "Dari sistem" (tombol Lihat, tanpa ganti/hapus) dan tidak masuk tabel dokumen. Karyawan hanya wajib upload foto rekening payroll; dokumen sekolah wajib jika mengajukan bantuan sekolah. Di review & cek kelengkapan HCIS, SK/KK diberi keterangan "diambil dari Data Karyawan".
- Status karyawan: Draft → Diajukan → Verifikasi HCS (tahap HCIS) → Proses Pengadaan (tahap OAD & PFA) → Proses Accounting & Tax (setelah dikirim ke ATA) → Selesai.
- Detail SPPD & detail Tiket PP punya timeline "Proses" (`procTimeline`, langkah `TL_STEPS`): Pengajuan dikirim → Pemeriksaan dokumen (HCS) → Penyusunan anggaran (HCS) → Persetujuan anggaran (HCS, Dept Head) → Proses pengadaan (OAD & PFA; PR, PO/GR, Nota Dinas digabung tanpa nomor dokumen; saat berjalan tampil "Di OAD"/"Di PFA") → Persetujuan pembayaran (HCS, Group Head) → Pembayaran (ATA) → Selesai. Tiap langkah: status (Selesai / Sedang diproses / Menunggu), unit, tanggal, dan petugas "Nama · Unit" (singkatan HCS/OAD/PFA/ATA). Langkah berjalan diberi latar kuning; langkah yang belum mulai abu-abu tanpa petugas. Data dari `riwayat_status` (dimuat ulang saat detail dibuka), sama di semua laptop. Petugas langkah berjalan hanya dari unit yang sedang memproses (bukan pengirim).

## Tiket Pulang Pergi (TPP)
- Hanya untuk SPPD yang sudah diajukan dan TIDAK membawa keluarga. Tidak ada approval GM/atasan unit kerja: langsung masuk antrean HCIS.
- Istilah (dokumen resmi): **Pulang** = kantor baru → domisili (berangkat ke keluarga); **Pergi** = domisili → kantor baru (kembali bertugas). Urutan di form/review/detail selalu Pulang lalu Pergi; tgl_pergi ≥ tgl_pulang.
- Kuota 1x per triwulan (TW I–IV tahun berjalan), dijaga juga di database (unique index per SPPD + tahun + triwulan, kecuali Ditolak). TPP pertama maks. 7 hari setelah SPPD diajukan (pengingat H-2); lewat batas = hak TW itu hangus, TW berikutnya boleh mengajukan. Notifikasi saat TW baru dimulai.
- Form: jenis (dipesankan kantor / reimburse; judul saja, tanpa teks keterangan), alat transportasi hanya 2: "Pesawat · Ekonomi" dan "Kereta · Eksekutif" (Bus & Kapal tidak dipakai; kelas otomatis, tidak bisa diubah), lokasi unit kerja (kantor baru), domisili (kampung halaman, dikonfirmasi), jarak tempuh (tabel jarak_domisili), TW pengajuan (otomatis), tanggal pulang & pergi.
- Rute memakai titik keberangkatan/kedatangan dari tabel master `titik_transportasi` (kota, jenis, nama, label, kode, urutan), tampil "label (kode)", mis. Semarang (SRG) → Solo (SOC). Kota kantor = kantor.kota, kota domisili = kampung_halaman. Kalau kota punya >1 titik (CGK/HLP, Gambir/Pasar Senen, Gubeng/Pasar Turi): reimburse boleh memilih, dipesankan kantor memakai urutan 1. Rute ditolak kalau titik kantor & domisili sama kodenya (mis. Surabaya–Gresik naik pesawat = Juanda keduanya).
- Dipesankan kantor: + jam keberangkatan pulang & pergi; tidak upload apa pun. Reimburse: nominal + e-ticket + bukti transaksi untuk pulang dan pergi (4 file).
- SK, KK, dan rekening payroll (dari pengajuan SPPD) terlampir otomatis sebagai kartu "Dari sistem".
- Status karyawan TPP: Diajukan / Diproses / Selesai / Ditolak (Diproses sejak HCIS mulai cek sampai ATA; tidak memakai status "Proses Pengadaan"; Selesai/Ditolak menunggu halaman ATA). Nomor TPP-YYYY-NNNNN.
- Riwayat Tiket PP ringkas: No. TPP, Periode (TW), Pulang – pergi, Jenis, Status, Aksi ("Lihat detail", "Lihat e-ticket"). Detail lengkap di layar Detail Tiket PP.
- Tombol "Lihat e-ticket" (pratinjau pulang & pergi) muncul setelah e-ticket terbit (dipesankan kantor; + notifikasi "E-ticket sudah terbit" dan unduh PDF contoh) atau setelah diunggah (reimburse). Juga ada di detail TPP halaman staf.

## Halaman staf: HCIS, OAD, PFA (alur 11 tahap)
Tahap (kolom `tahap_hcis`, berlaku untuk SPPD dan Tiket PP; "Kirim …" = tombol penutup tahap, bukan tahap tersendiri):
- HCIS: 0 Diterima → 1 Cek kelengkapan → 2 Susun RAB → 3 Approval Dept Head HCIS (simulasi "Setujui RAB", lalu tombol "Kirim RAB ke OAD")
- OAD: 4 Terima RAB → 5 Buat PR (lalu "Kirim ke PFA")
- PFA: 6 Terima PR → 7 Upload PO & GR (nilai DB tetap 'Buat PO & GR'; lalu "Kirim ke OAD")
- OAD: 8 Buat Nota Dinas (TPP: aktif setelah HCIS membuat Permohonan Penggantian Biaya) → 9 Approval Group Head (simulasi "Setujui Nota Dinas", lalu "Kirim ke ATA")
- 10 Diserahkan ke ATA
- Tampilan sama untuk ketiga role (gaya HCIS): antrean per karyawan, detail karyawan.
- Stepper hanya berisi langkah role yang login (`ROLE_STEPS`), tanpa label role: HCIS = Diterima → Cek kelengkapan → Susun RAB → Approval Dept Head HCIS → Kirim RAB ke OAD (+ Buat Permohonan untuk TPP); OAD = Terima RAB → Buat PR → Kirim ke PFA → Buat Nota Dinas → Approval Group Head → Kirim ke ATA; PFA = Terima PR → Upload PO & GR → Kirim ke OAD. Kalau kasus sedang di role lain/sudah diserahkan: satu baris ringkas ("Diteruskan ke OAD · Buat PR", "Masih di HCIS · …", "Diserahkan ke ATA"), tanpa kartu tahap.
- Antrean digabung per karyawan: satu baris = nama, NPP, unit, badge tahap SPPD dan tiap TPP. KPI dihitung per pengajuan. Filter: HCIS = Sedang diproses / Sudah diserahkan ke ATA / Semua; OAD & PFA = Menunggu (role itu) / Sudah dikerjakan / Semua (hanya berkas yang sudah sampai ke role itu). Pencarian nama, NPP, unit, nomor pengajuan. HCIS: antrean diurutkan tanggal pengajuan (tertua dari pengajuan yang masih diproses) paling lama di atas, kolom "Tanggal pengajuan"; pengajuan dalam satu karyawan juga urut tanggal.
- Detail karyawan: data karyawan + dokumen bersama (SK, KK, rekening) sekali di atas, lalu tab "SPPD Mutasi" dan "Tiket PP (n)" (pilih pengajuan kalau >1). Saat dibuka, pengajuan yang menunggu role itu dipilih otomatis.
- Tahap milik role lain tampil read-only (baris ringkas + data & dokumen). HCIS tetap bisa memantau sampai ATA.
- Kolom kanan SPPD: (Dokumen sekolah kalau ada) + Dokumen proses (RAB · HCIS, PR · OAD, PO & GR · PFA, PB · HCIS, ND · OAD). Tidak ada kartu "Data pengajuan" / "Keluarga (KK)". TPP: Data Tiket PP + dokumen.
- Susun RAB SPPD: jumlah orang cukup "N orang"; rute pengepakan "Kota asal → Kota baru" (`kotaPendek`, mis. Jakarta → Semarang) tanpa wilayah/tabel.
- Cek kelengkapan: hanya tombol "Lengkap, susun RAB" (tidak ada "Minta kelengkapan"; karyawan tidak bisa submit kalau belum lengkap).
- Approval Dept Head HCIS: tombol Kembalikan, Pratinjau RAB, Setujui RAB.
- Teks ringkas: tanpa paragraf penjelasan di kartu tahap; maks. satu baris bantuan per bagian; penjelasan aturan di ikon (i) (`tip()`, tooltip) atau menu Panduan; tombol 1–3 kata; info yang sama tidak diulang di satu layar.
- PO & GR dibuat di SAP, bukan di JM-Click: PFA mengunggah file PO & file GR (PDF/JPG/PNG, maks. 10 MB) dan mengisi Nomor PO, Nomor GR, tanggal posting, nilai. Nilai wajib sama dengan total RAB (peringatan langsung + ditolak saat simpan). Link "Pakai file contoh" mengisi nomor berikutnya, tanggal hari ini, nilai RAB, dan file contoh. "Simpan PO & GR" → `dokumen_pengadaan` (nomor, tanggal, nilai, nama_file, ukuran_kb, path_storage, diunggah_pada, dibuat_oleh/role); lalu "Kirim ke OAD". Tombol Lihat (`hcpgfile`, di form PFA, kartu Kirim ke OAD, dan Dokumen proses OAD/HCIS) membuka file asli (PDF lewat pdf.js / gambar) di modal kalau diunggah di browser ini; selain itu (file contoh / laptop lain) dokumen contoh PO (hijau) / GR (pink) berwatermark SPESIMEN + nama file.
- Notifikasi staf (lonceng + menu Notifikasi; klik membuka kasusnya): OAD saat RAB masuk, saat PO & GR kembali, dan saat HCIS membuat Permohonan (TPP); PFA saat PR masuk; HCIS saat PO & GR TPP dikirim PFA ("Buat Permohonan Penggantian Biaya"). Karyawan: diverifikasi HCS, masuk proses pengadaan, diteruskan ke ATA.
- Tiket PP:
  - Cek kelengkapan (HCIS): Form permohonan TPP, Copy form SPPD, SK, KK, Rekening payroll, Tiket transportasi PP, Tagihan travel agent (hanya dipesankan kantor). Dipesankan kantor: HCIS mengisi detail tiket per perjalanan (operator, rute, tanggal, jam, biaya), unggah e-ticket pulang/pergi + tagihan travel agent, lalu "Terbitkan e-ticket" (baru bisa lanjut setelah itu).
  - RAB TPP (tabel rab_tpp, nomor RAB-TPP-YYYY-NNNN): judul "RENCANA ANGGARAN BIAYA (RAB) PENGGANTIAN TIKET TRANSPORTASI UNTUK FASILITAS PULANG DAN PERGI KARYAWAN PENUGASAN", 2 baris Pulang/Pergi (angkutan + kelas, tujuan, hari/tgl, biaya), Total, Terbilang, Ket "TWx tahun", tanpa pajak. Biaya: reimburse = nominal karyawan; dipesankan kantor = biaya dari detail tiket.
  - Tahap 8: HCIS membuat "Permohonan Penggantian Biaya ≤ Rp 50.000.000" (PB, nomor EB3.HM.02.N; Kepada HCS Group Head, Dari HCIS Dept Head; tanda tangan "Yang mengajukan, HCIS Department Head" dan "Menyetujui, HCS Group Head") setelah PFA mengirim PO & GR: tugas HCIS (Pratinjau + Buat), langkah stepper HCIS TPP ke-6 "Buat Permohonan", badge antrean "Buat Permohonan" (`pbTask`/`pbPending`; `tahap_hcis` tetap 8). OAD hanya melihat PB sebagai lampiran; "Buat Nota Dinas" TPP nonaktif sampai PB ada. Rantai dokumen: PR → PO → GR → PB → ND.
  - PR/PO/GR/ND memakai format SPPD dengan teks Tiket PP; pembayaran ND: dipesankan kantor = rekening travel agent, reimburse = rekening payroll.
- RAB dihitung dari tabel hak: uang harian = orang × hari × tarif level; pengepakan dari tabel (asal Jabotabek) atau manual; sewa; penginapan; bantuan sekolah (manual); pajak 5%; diterima = total − pajak. Anak yang ditolak tidak dihitung. Menu "Tabel Hak & Kebutuhan" hanya di HCIS.
- Setiap tahap punya tombol "Pratinjau …" + tombol lanjut. Pratinjau opsional.
- Format dokumen RAB, PR, PO (latar hijau), GR (latar pink), PB, Nota Dinas meniru contoh dokumen user; nama pejabat, rekening, angka budget = placeholder. Nota Dinas dibuat berstatus "Menunggu approval", jadi "Final" setelah Group Head setuju; PR/PO/GR/PB langsung "Final".
- Status karyawan SPPD: HCIS mulai proses → Verifikasi HCS; Kirim RAB ke OAD → Proses Pengadaan; Kirim ke ATA → Proses Accounting & Tax.

## Dokumen contoh (spesimen)
- Pratinjau SK Mutasi (format Keputusan Direksi 2 halaman: kop teks, nomor, Menimbang, Mengingat, Memutuskan, tanda tangan placeholder + lampiran tabel jabatan lama/baru), Kartu Keluarga (tabel anggota dari tabel `keluarga`; jenis kelamin dari NIK; NIK & tgl lahir karyawan dibuat otomatis), foto buku rekening payroll, e-ticket pesawat/kereta (kode booking, penumpang, kode bandara/stasiun, jam, kelas, kursi, harga), bukti pembayaran (reimburse), dan tagihan travel agent (dipesankan kantor) digambar di canvas (`dummyFile()` + `DOC_GEN`) dari data database.
- Wajib: watermark "SPESIMEN – DATA DUMMY" di setiap dokumen; tanpa lambang Garuda/logo pemerintah/logo perusahaan; maskapai, operator kereta, bank, dan agen perjalanan memakai nama fiktif (Angkasa Demo Air, Kereta Demo Ekspres, Bank Demo Sejahtera, Travel Demo Wisata). Nomor rekening = nomor contoh.
- Dipakai di form karyawan (SK & KK "dari sistem", kartu sistem Tiket PP), checklist & dokumen di halaman staf, dan tombol "Lihat e-ticket". File yang benar-benar diunggah di browser yang sama tetap ditampilkan apa adanya.

## Aturan bisnis (System)
- Jarak kantor lama–baru ≥ 100 km jalur darat (snapshot Google Maps + link cek rute).
- Anak usia ≥ 25 tahun per tanggal pengajuan ditolak otomatis.
- NIK 16 digit, tidak boleh dobel. File maks. 10 MB, PDF/JPG/PNG.
- Dokumen sekolah wajib jika mengajukan bantuan sekolah.

## Database (rencana, Supabase)
- Rancangan lengkap: `Rancangan_Database_SPPD_Mutasi_fix.xlsx` (23 tabel termasuk jarak_domisili, rab_tpp & titik_transportasi; sheet Ringkasan, Relasi, dan Alur & Role).
- SQL: `supabase-tahap1.sql` → `tahap2` → `tahap3` → `tahap4` → `supabase-file-kk.sql` → `supabase-tpp1-karyawan.sql` → `supabase-tpp2-hcis.sql` → `supabase-tpp3-titik.sql` → `supabase-alur-oad-pfa.sql` → `supabase-pfa-upload-timeline.sql` → `supabase-karyawan-12408.sql`, lalu `supabase-reset-demo.sql`. Database yang sudah berjalan sebelum kolom `karyawan.file_kk` ada: jalankan `supabase-file-kk.sql` (sekali, aman diulang) (dijalankan manual di SQL Editor). Setiap ada file tahap baru, jalankan ulang `supabase-reset-demo.sql`. SQL Editor membatalkan semua isi file kalau ada satu error; cek hasilnya lewat API setelah dijalankan.
- Bertahap:
  - Tahap 1 (SUDAH): kantor, karyawan, sk_mutasi, pengajuan_sppd, dokumen (form karyawan muncul di antrean HCIS lintas laptop)
  - Tahap 2 (SUDAH): jarak_kantor, keluarga, pengajuan_keluarga, notifikasi, riwayat_status
  - Tahap 3 (SUDAH): tarif_* (dibaca saat HCIS login), rab (no RAB-HCIS-YYYY-NNNN, upsert per pengajuan), checklist_kelengkapan, tiket_pp (+ dokumen.tpp_id)
  - Tahap 4 (SUDAH): akun, approval, dokumen_pengadaan (PR/PO/GR/ND, rantai referensi_id), login Supabase Auth + Row Level Security per role.
    Supabase Auth wajib punya email, jadi kode memetakan NPP → ID internal `<npp>@jmclick.test` (tidak pernah tampil ke pengguna). Aturan akses:
    - tanpa login: tidak bisa baca/tulis tabel apa pun (kecuali fungsi `reset_demo()`)
    - karyawan: hanya data miliknya; tidak bisa melihat RAB, cek kelengkapan, approval, dokumen pengadaan
    - pemroses / `is_hcs()` (hcis, dept_head_hcis, oad, group_head, pfa): baca & proses semua; ATA: baca semua
    - nomor SPPD-MTS & TPP dibuat fungsi database `next_no_pengajuan()` / `next_no_tpp()`; RAB/PR/PO/GR/ND dari nomor terbesar + 1
  - Alur OAD & PFA (SUDAH, `supabase-alur-oad-pfa.sql`): role `pfa` + karyawan/akun 50021 & user login; tahap baru di `tahap_hcis` (pengajuan_sppd & tiket_pp); status SPPD + "Proses Pengadaan"; kolom otomatis `posisi` (hcis/oad/pfa/ata = siapa yang memegang berkas); `approval` objek RAB (Dept Head) & ND (Group Head) + `dicatat_oleh`/`dicatat_role`; `dokumen_pengadaan.dibuat_role`. RLS: insert dokumen_pengadaan wajib `dibuat_oleh = auth_npp()` dan `dibuat_role = auth_role()`; approval wajib `dicatat_oleh = auth_npp()` dan `dicatat_role = auth_role()`.
  - Upload PFA & timeline (SUDAH, `supabase-pfa-upload-timeline.sql`): `dokumen_pengadaan` + nama_file, ukuran_kb (≤ 10240), diunggah_pada; `riwayat_status` + jenis (status / tahap / approval), petugas_npp, petugas_nama, petugas_unit (nama & unit diisi trigger `riwayat_isi_petugas` dari tabel karyawan, supaya karyawan bisa membaca nama petugas tanpa akses ke tabel karyawan). Kode mencatat jenis 'tahap' setiap tahap berubah (oleh = akun yang login) dan 'approval' saat simulasi Dept Head / Group Head (petugas = pejabat penyetuju).
- index.html memanggil REST API Supabase lewat `fetch` (fungsi `sb()`, kirim token login; token kedaluwarsa diperbarui otomatis), tanpa library. Sesi login hanya di memori (muat ulang = login lagi). Data Supabase dipetakan ke `S.subs` / `S.notifs` / `S.hc` supaya tampilan tidak berubah.
- Masih di localStorage (key `sppd-mutasi-proto-v6`): draft form, konfirmasi kampung halaman TPP, log aktivitas, cache kasus HCIS (diisi ulang dari database). Tampilan & alur JANGAN berubah.
- Kondisi awal demo: Budi (10234) BELUM mengajukan SPPD untuk SK-MUT/0457 (tombol "Isi Form", notifikasi "SK Mutasi terbit" belum dibaca); Rina (10871) = pengajuan baru yang diproses HCIS dari awal (Diajukan / Diterima, belum ada RAB); Agus (11302) = contoh kasus yang sudah diserahkan ke ATA (RAB oleh HCIS, PR & ND oleh OAD 30045, PO & GR diunggah PFA 50021, ND disetujui Group Head; riwayat lengkap per langkah untuk timeline) + TPP-2026-00018 (reimburse, Diajukan). Antrean OAD/PFA kosong di filter "Menunggu"; Agus muncul di "Sudah dikerjakan". Teguh Wicaksono (12408, Group Head Operasi, grade BOD-1 / level 2, unit Divisi Operasi, kampung halaman Kota Malang) baru menerima SK-MUT/0478/DIR/XII/2026 (Kantor Pusat Jakarta → General Manager Cabang Surabaya, efektif 4 Jan 2027), KK istri + 2 anak (keluarga id 7–9), notifikasi "SK Mutasi terbit" belum dibaca, BELUM ada transaksi (tidak muncul di antrean staf).
- Tombol "Reset data demo" (halaman login) memanggil fungsi database `reset_demo()` (`supabase-reset-demo.sql`): hapus semua transaksi (termasuk tabel Tahap 3–4 kalau sudah ada), isi ulang contoh data, lalu hapus localStorage di browser itu. Data master tidak disentuh.
- Contoh data transaksi harus sama di Excel dan `reset_demo()` (sumber utama). `supabase-tahap1/2/3/4.sql` berisi contoh data versi awal; file migrasi berikutnya + `reset_demo()` memperbaruinya.
- Hanya pakai publishable/anon key di index.html. JANGAN pernah taruh secret/service_role key di kode atau repo.

## Aturan kerja
- Satu file index.html, vanilla HTML/CSS/JS. pdf.js 3.11.174 dari cdnjs (baca file sebagai ArrayBuffer).
- Event lewat atribut data-act (delegasi). Input: data-f (form), data-t (TPP), data-hc (halaman staf), data-doc (upload).
- Halaman staf memakai satu kode untuk tiga role (`S.role` = hcis / oad / pfa; `HC_STAGES`, `STAGE_ROLE`, `DONE`, `ROLE_STEPS`); aksi tahap ditolak kalau tahapnya milik role lain.
- Gaya Figma JM-CLICK: font Inter, biru #08578F, navy #002A5C, tombol back #77A4C7.
- Semua data dummy. Jangan pakai data karyawan asli.
- Label UI Bahasa Indonesia. User suka penjelasan singkat dan praktis.
- Setelah mengubah kode: tes alur karyawan → HCIS (kirim RAB) → OAD (PR) → PFA (PO & GR) → OAD (Nota Dinas, ACC Group Head, kirim ATA), cek status & timeline karyawan (nama petugas tiap langkah), pastikan tidak ada error di console.
