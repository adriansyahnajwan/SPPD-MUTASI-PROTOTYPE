-- ============================================================
-- SPPD Mutasi JM-Click · Fungsi reset_demo()
-- Dipanggil tombol "Reset data demo" di halaman login (POST /rest/v1/rpc/reset_demo).
-- Jalankan SETELAH semua file SQL tahap (tahap1-4, file-kk, tpp1-karyawan, tpp2-hcis, tpp3-titik, alur-oad-pfa, pfa-upload-timeline, karyawan-12408).
-- Setiap kali file tahap baru dijalankan, jalankan ulang file ini.
-- Cara pakai: Supabase > SQL Editor > New query > paste semua > Run
--
-- Yang dilakukan (dalam satu transaksi):
--  1. Hapus SEMUA data transaksi: pengajuan_sppd, dokumen, pengajuan_keluarga,
--     notifikasi, riwayat_status, dan tabel Tahap 3-4 & TPP (tiket_pp, rab, rab_tpp, approval,
--     dokumen_pengadaan, checklist_kelengkapan) kalau tabelnya sudah ada.
--  2. Isi ulang contoh data dari Rancangan_Database_SPPD_Mutasi_fix.xlsx:
--     Budi (10234) & Teguh (12408, BOD-1, SK baru terbit) BELUM mengajukan SPPD; Rina (10871) pengajuan baru yang mulai dari awal
--     (Diajukan / Diterima); Agus (11302) contoh kasus yang sudah diserahkan ke ATA
--     (alur baru: RAB oleh HCIS, PR oleh OAD, PO & GR oleh PFA, Nota Dinas oleh OAD + approval Group Head).
--  Data master (karyawan, sk_mutasi, kantor, jarak_kantor, keluarga, tarif_*) tidak disentuh.
--  Nomor SPPD-MTS kembali ke awal karena dihitung dari nomor terbesar yang ada (00141 → berikutnya 00142).
--  Id internal (identity) sengaja tidak di-restart supaya data lama di browser lain tidak
--  tertukar dengan pengajuan baru yang kebetulan mendapat id sama.
--
-- KHUSUS PROTOTIPE (data dummy). Hapus/ganti fungsi ini di Tahap 4 sebelum ada data asli.
-- Contoh data Tahap 4 (approval, dokumen_pengadaan) ikut diisi ulang. Akun & user login tidak disentuh.
-- Fungsi ini sengaja boleh dipanggil TANPA login (tombol ada di halaman login). Siapa pun yang
-- membuka situs bisa mereset data demo; hapus grant ke anon kalau tidak diinginkan.
-- Nomor TPP dan RAB juga kembali ke awal (dihitung dari nomor terbesar: TPP-2026-00018, RAB-HCIS-2026-0491).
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
                           'riwayat_status','notifikasi','pengajuan_keluarga','dokumen',
                           'tiket_pp','pengajuan_sppd'] loop
    if to_regclass('public.'||t) is not null then
      execute format('delete from %I where true', t);
    end if;
  end loop;

  -- 2. Contoh data awal (sama dengan Excel)
  insert into pengajuan_sppd (id, no_pengajuan, npp, no_sk, jarak_km, bawa_keluarga, bantuan_sekolah, status, tahap_hcis, diajukan_pada, catatan) values
   (2,'SPPD-MTS-2026-00139','10871','SK-MUT/0462/DIR/XI/2026',140,true, true, 'Diajukan',               'Diterima',         '2026-11-18',null),
   (3,'SPPD-MTS-2026-00141','11302','SK-MUT/0469/DIR/XI/2026',770,false,false,'Proses Accounting & Tax','Diserahkan ke ATA','2026-11-19',null);

  -- Tahap 3 (dilewati kalau tabelnya belum dibuat)
  if to_regclass('public.tiket_pp') is not null then
    -- Pulang = kantor baru -> domisili (tgl_pulang); Pergi = domisili -> kantor baru (tgl_pergi)
    -- Kereta (Eksekutif): Surabaya Gubeng (SGU, titik 14) <-> Gresik Indro (IDO, titik 21)
    insert into tiket_pp (id, no_tpp, pengajuan_id, skema, alat_transportasi, triwulan, tahun, jarak_km, asal, tujuan,
                          titik_kantor_id, titik_domisili_id,
                          tgl_pulang, jam_pulang, tgl_pergi, jam_pergi, nominal_pulang, nominal_pergi, status, diajukan_pada) values
     (1,'TPP-2026-00018',3,'reimburse','Kereta',4,2026,27.4,'sby','Kab. Gresik, Jawa Timur',
      14,21,
      '2026-11-20',null,'2026-11-22',null,450000,450000,'Diajukan','2026-11-22');
  end if;
  if to_regclass('public.rab') is not null then
    insert into rab (id, no_rab, pengajuan_id, level_kelompok, jumlah_orang, jumlah_hari, tarif_harian, pengepakan, pengepakan_manual, sewa, penginapan, bantuan_sekolah, catatan, dibuat_oleh, dibuat_pada) values
     (1,'RAB-HCIS-2026-0491',3,'6/7',1,5,575000,2000000,false,10000000,3200000,0,null,'20117','2026-11-20 10:15+07');
  end if;
  if to_regclass('public.checklist_kelengkapan') is not null then
    insert into checklist_kelengkapan (id, pengajuan_id, item, wajib, hasil, catatan, dicek_oleh, dicek_pada) values
     (1,3,'form',true,'Lengkap',null,'20117','2026-11-20 09:00+07'),
     (2,3,'sk',true,'Lengkap',null,'20117','2026-11-20 09:00+07'),
     (3,3,'kk',true,'Lengkap',null,'20117','2026-11-20 09:00+07'),
     (4,3,'rekening',true,'Lengkap',null,'20117','2026-11-20 09:00+07'),
     (5,3,'sekolah_asal',false,'Tidak berlaku','Tidak mengajukan bantuan sekolah','20117','2026-11-20 09:00+07');
  end if;

  -- Tahap 4 (dilewati kalau tabelnya belum dibuat)
  if to_regclass('public.approval') is not null then
    -- RAB disetujui Dept Head HCIS (dicatat HCIS); Nota Dinas disetujui Group Head (dicatat OAD)
    insert into approval (id, objek, objek_no, urutan, approver_npp, peran, keputusan, catatan, waktu, dicatat_oleh, dicatat_role) values
     (1,'RAB','RAB-HCIS-2026-0491',1,'20101','dept_head_hcis','Disetujui',null,'2026-11-20 14:00+07','20117','hcis'),
     (2,'ND', 'EB.KU06.3451',      1,'20001','group_head',    'Disetujui',null,'2026-11-21 15:00+07','30045','oad');
  end if;
  if to_regclass('public.dokumen_pengadaan') is not null and to_regclass('public.rab') is not null then
    -- PR & Nota Dinas dibuat OAD (Rudi, 30045); PO & GR dibuat di SAP lalu diunggah PFA (Andi, 50021)
    insert into dokumen_pengadaan (id, jenis, nomor, rab_id, referensi_id, tanggal, nilai, status, dibuat_oleh, dibuat_role, path_storage, nama_file, ukuran_kb, diunggah_pada) values
     (1,'PR','1000310121',  1,null,'2026-11-20',18075000,'Final','30045','oad','pengadaan/pr-1000310121.pdf',null,null,null),
     (2,'PO','4000301041',  1,1,   '2026-11-21',18075000,'Final','50021','pfa','pengadaan/po-4000301041.pdf','PO_4000301041.pdf',180,'2026-11-21 09:40+07'),
     (3,'GR','5000392721',  1,2,   '2026-11-21',18075000,'Final','50021','pfa','pengadaan/gr-5000392721.pdf','GR_5000392721.pdf',150,'2026-11-21 09:45+07'),
     (4,'ND','EB.KU06.3451',1,3,   '2026-11-21',18075000,'Final','30045','oad','pengadaan/nd-3451.pdf',null,null,null);
  end if;

  insert into dokumen (id, pengajuan_id, tpp_id, jenis, nama_file, tipe_file, ukuran_kb, path_storage, diunggah_pada) values
   (5,3,   null,'sk',             'SK_Mutasi_Agus.pdf',  'PDF',790,'sppd/00141/sk.pdf',  '2026-11-19 10:02+07'),
   (6,null,1,   'tiket_pulang',   'Tiket_Pulang_Agus.pdf',     'PDF',300,'tpp/00018/tiket_pulang.pdf','2026-11-22 15:10+07'),
   (7,null,1,   'bukti_pulang',   'Bukti_Bayar_Pulang_Agus.png','PNG',210,'tpp/00018/bukti_pulang.png','2026-11-22 15:11+07'),
   (8,null,1,   'tiket_pergi',    'Tiket_Pergi_Agus.pdf',      'PDF',290,'tpp/00018/tiket_pergi.pdf', '2026-11-22 15:12+07'),
   (9,null,1,   'bukti_pergi',    'Bukti_Bayar_Pergi_Agus.png','PNG',205,'tpp/00018/bukti_pergi.png', '2026-11-22 15:13+07');
  -- Pastikan nomor id otomatis berikutnya tidak bentrok dengan id contoh di atas
  perform setval(pg_get_serial_sequence('dokumen','id'),
                 greatest(coalesce(pg_sequence_last_value(pg_get_serial_sequence('dokumen','id')::regclass),0),(select max(id) from dokumen)));

  insert into pengajuan_keluarga (id, pengajuan_id, keluarga_id, usia_saat_pengajuan, status, alasan_tolak) values
   (5,2,5,38,'Diterima',null),
   (6,2,6, 9,'Diterima',null);

  insert into notifikasi (id, penerima_npp, judul, pesan, referensi, dibaca, dibuat_pada) values
   (1,'10234','SK Mutasi terbit','Silakan isi form SPPD Mutasi.','SK-MUT/0457/DIR/XI/2026',false,'2026-11-12 08:00+07'),
   (2,'12408','SK Mutasi terbit','Silakan isi form SPPD Mutasi.','SK-MUT/0478/DIR/XII/2026',false,'2026-12-01 08:00+07'),
   (3,'11302','Pengingat Tiket PP','Batas pengajuan Tiket PP pertama tinggal 2 hari.','SPPD-MTS-2026-00141',true,'2026-11-24 07:00+07');

  -- jenis: status (status karyawan) / tahap (langkah proses) / approval (petugas_npp = pejabat penyetuju).
  -- petugas_nama & petugas_unit diisi trigger dari tabel karyawan (supabase-pfa-upload-timeline.sql).
  insert into riwayat_status (id, objek, objek_id, status_lama, status_baru, oleh_npp, waktu, catatan, jenis, petugas_npp) values
   ( 1,'pengajuan_sppd',3,null,'Diajukan','11302','2026-11-19 10:05+07',null,'status',null),
   ( 2,'pengajuan_sppd',3,'Diajukan','Verifikasi HCS','20117','2026-11-19 14:00+07','Mulai diproses HCIS','status',null),
   ( 3,'pengajuan_sppd',3,'Verifikasi HCS','Proses Pengadaan','20117','2026-11-20 14:30+07','RAB dikirim ke OAD','status',null),
   ( 4,'pengajuan_sppd',3,'Proses Pengadaan','Proses Accounting & Tax','30045','2026-11-21 15:30+07','Diserahkan ke ATA','status',null),
   ( 5,'pengajuan_sppd',3,'Diterima','Cek kelengkapan','20117','2026-11-19 14:00+07',null,'tahap',null),
   ( 6,'pengajuan_sppd',3,'Cek kelengkapan','Susun RAB','20117','2026-11-20 09:00+07',null,'tahap',null),
   ( 7,'pengajuan_sppd',3,'Susun RAB','Approval Dept Head HCIS','20117','2026-11-20 10:15+07',null,'tahap',null),
   ( 8,'pengajuan_sppd',3,null,'RAB disetujui Dept Head HCIS','20117','2026-11-20 14:00+07','RAB-HCIS-2026-0491','approval','20101'),
   ( 9,'pengajuan_sppd',3,'Approval Dept Head HCIS','Terima RAB','20117','2026-11-20 14:30+07',null,'tahap',null),
   (10,'pengajuan_sppd',3,'Terima RAB','Buat PR','30045','2026-11-20 15:00+07',null,'tahap',null),
   (11,'pengajuan_sppd',3,'Buat PR','Terima PR','30045','2026-11-20 16:00+07',null,'tahap',null),
   (12,'pengajuan_sppd',3,'Terima PR','Buat PO & GR','50021','2026-11-21 08:30+07',null,'tahap',null),
   (13,'pengajuan_sppd',3,'Buat PO & GR','Buat Nota Dinas','50021','2026-11-21 10:00+07',null,'tahap',null),
   (14,'pengajuan_sppd',3,'Buat Nota Dinas','Approval Group Head','30045','2026-11-21 13:00+07',null,'tahap',null),
   (15,'pengajuan_sppd',3,null,'Nota Dinas disetujui Group Head','30045','2026-11-21 15:00+07','EB.KU06.3451','approval','20001'),
   (16,'pengajuan_sppd',3,'Approval Group Head','Diserahkan ke ATA','30045','2026-11-21 15:30+07',null,'tahap',null),
   (17,'tiket_pp',1,null,'Diajukan','11302','2026-11-22 15:13+07',null,'status',null);
  perform setval(pg_get_serial_sequence('riwayat_status','id'),
                 greatest(coalesce(pg_sequence_last_value(pg_get_serial_sequence('riwayat_status','id')::regclass),0),(select max(id) from riwayat_status)));
end;
$$;

revoke all on function reset_demo() from public;
grant execute on function reset_demo() to anon, authenticated;

-- Terapkan kondisi awal sekarang juga
select reset_demo();
