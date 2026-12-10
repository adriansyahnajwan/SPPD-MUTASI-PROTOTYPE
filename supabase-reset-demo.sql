-- ============================================================
-- SPPD Mutasi JM-Click · Fungsi reset_demo()
-- Dipanggil tombol "Reset data demo" di halaman login (POST /rest/v1/rpc/reset_demo).
-- Jalankan SETELAH semua file SQL tahap (tahap1-4, file-kk, tpp1-karyawan, tpp2-hcis, tpp3-titik, alur-oad-pfa, pfa-upload-timeline, karyawan-12408, gabung-surat-paket, pernyataan-pesan-tiket, revisi-role).
-- Setiap kali file tahap baru dijalankan, jalankan ulang file ini.
-- Cara pakai: Supabase > SQL Editor > New query > paste semua > Run
--
-- Yang dilakukan (dalam satu transaksi):
--  1. Hapus SEMUA data transaksi: pengajuan_sppd, dokumen, pengajuan_keluarga,
--     notifikasi, riwayat_status, dan tabel Tahap 3-4 & TPP (tiket_pp, rab, rab_tpp, approval,
--     dokumen_pengadaan, checklist_kelengkapan) kalau tabelnya sudah ada.
--  2. Isi ulang contoh data dari Rancangan_Database_SPPD_Mutasi_fix.xlsx:
--     Budi (10234), Agus (11302, keluarga tidak ikut pindah → berhak Tiket PP, diajukan terpisah lewat menu Tiket PP) dan
--     Teguh (12408, BOD-1) BELUM mengajukan SPPD (notifikasi "SK Mutasi terbit");
--     Rina (10871) pengajuan baru yang mulai dari awal (Diajukan / Diterima) + Surat Perintah (Dokumen A) otomatis.
--  Data master (karyawan, sk_mutasi, kantor, jarak_kantor, keluarga, tarif_*) tidak disentuh.
--  Nomor SPPD-MTS kembali ke awal karena dihitung dari nomor terbesar yang ada (00139 → berikutnya 00140).
--  Id internal (identity) sengaja tidak di-restart supaya data lama di browser lain tidak
--  tertukar dengan pengajuan baru yang kebetulan mendapat id sama.
--
-- KHUSUS PROTOTIPE (data dummy). Hapus/ganti fungsi ini di Tahap 4 sebelum ada data asli.
-- Contoh data Tahap 4 (approval, dokumen_pengadaan) ikut diisi ulang. Akun & user login tidak disentuh.
-- Fungsi ini sengaja boleh dipanggil TANPA login (tombol ada di halaman login). Siapa pun yang
-- membuka situs bisa mereset data demo; hapus grant ke anon kalau tidak diinginkan.
-- Nomor TPP, RAB, PR/PO/GR/ND, dan EB.HM.03.02 juga kembali ke awal (dihitung dari nomor terbesar yang ada).
-- File di Storage tidak dihapus (Storage hanya bisa dihapus lewat API); unggahan berikutnya menimpa path yang sama.
-- ============================================================

create or replace function reset_demo()
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  t text;
begin
  -- 1. Kosongkan transaksi (urutan: anak dulu, baru induk)
  foreach t in array array['dokumen_pengadaan','approval','rab_tpp','rab','checklist_kelengkapan',
                           'riwayat_status','notifikasi','pengajuan_keluarga','dokumen','surat_perjalanan',
                           'tiket_pp','pengajuan_sppd'] loop
    if to_regclass('public.'||t) is not null then
      execute format('delete from %I where true', t);
    end if;
  end loop;

  -- 2. Contoh data awal (sama dengan Excel). Trigger surat_perintah_otomatis membuat Dokumen A (EB.HM.03.02.1001).
  insert into pengajuan_sppd (id, no_pengajuan, npp, no_sk, jarak_km, bawa_keluarga, bantuan_sekolah, status, tahap_hcis, diajukan_pada, catatan, no_telp, rumah_dinas, pernyataan_pada, acc_atasan_pada) values
   (2,'SPPD-MTS-2026-00139','10871','SK-MUT/0462/DIR/XI/2026',140,true,true,'Diajukan','Diterima','2026-11-18',null,'081200010871',false,'2026-11-18 09:30+07','2026-11-18 09:15+07');

  insert into dokumen (id, pengajuan_id, tpp_id, jenis, nama_file, tipe_file, ukuran_kb, path_storage, diunggah_pada) values
   (1,2,null,'rekening',    'rekening_payroll_Rina.jpg',   'JPG',240,'10871/sppd/00139/rekening.jpg',    '2026-11-18 09:20+07'),
   (2,2,null,'sekolah_asal','ket_pindah_SDN_Bandung.pdf',  'PDF',310,'10871/sppd/00139/sekolah_asal.pdf','2026-11-18 09:22+07'),
   (3,2,null,'sekolah_baru','ket_daftar_SDN_Jakarta.pdf',  'PDF',295,'10871/sppd/00139/sekolah_baru.pdf','2026-11-18 09:24+07');
  perform setval(pg_get_serial_sequence('dokumen','id'),
                 greatest(coalesce(pg_sequence_last_value(pg_get_serial_sequence('dokumen','id')::regclass),0),(select max(id) from dokumen)));

  -- Surat Pernyataan Rina: suami & anak ikut pindah (ikut pindah, keterangan waktu kepindahan); No. HP = karyawan.no_hp; sudah di-ACC atasan
  insert into pengajuan_keluarga (id, pengajuan_id, keluarga_id, usia_saat_pengajuan, status, alasan_tolak, anak_ke, ikut_pindah, ket_pindah) values
   (5,2,5,38,'Diterima',null,null,true,'Bersamaan dengan karyawan'),
   (6,2,6, 9,'Diterima',null,1,true,'Akhir semester ganjil');

  insert into notifikasi (id, penerima_npp, judul, pesan, referensi, dibaca, dibuat_pada) values
   (1,'10234','SK Mutasi terbit','Silakan isi form SPPD Mutasi.','SK-MUT/0457/DIR/XI/2026',false,'2026-11-12 08:00+07'),
   (2,'12408','SK Mutasi terbit','Silakan isi form SPPD Mutasi.','SK-MUT/0478/DIR/XII/2026',false,'2026-12-01 08:00+07'),
   (3,'11302','SK Mutasi terbit','Silakan isi form SPPD Mutasi.','SK-MUT/0469/DIR/XI/2026',false,'2026-11-13 08:00+07');

  -- jenis: status (status karyawan) / tahap (langkah proses) / approval (petugas_npp = pejabat penyetuju).
  -- petugas_nama & petugas_unit diisi trigger dari tabel karyawan (supabase-pfa-upload-timeline.sql).
  insert into riwayat_status (id, objek, objek_id, status_lama, status_baru, oleh_npp, waktu, catatan, jenis, petugas_npp) values
   (1,'pengajuan_sppd',2,null,'Diajukan','10871','2026-11-18 09:30+07',null,'status',null);
  perform setval(pg_get_serial_sequence('riwayat_status','id'),
                 greatest(coalesce(pg_sequence_last_value(pg_get_serial_sequence('riwayat_status','id')::regclass),0),(select max(id) from riwayat_status)));
end;
$$;

revoke all on function reset_demo() from public;
grant execute on function reset_demo() to anon, authenticated;

-- Terapkan kondisi awal sekarang juga
select reset_demo();
