-- ============================================================
-- SPPD Mutasi JM-Click · Revisi: SPPD & Tiket PP dipisah, Surat Pernyataan, syarat Tiket PP, Pesan tiket di OAD
-- Jalankan SETELAH supabase-gabung-surat-paket.sql, lalu jalankan ulang supabase-reset-demo.sql.
-- Aman dijalankan ulang. Semua data DUMMY.
-- Cara pakai: Supabase > SQL Editor > New query > paste semua > Run
--
-- 1. Tiket PP tidak lagi digabung ke SPPD: kolom gabung (tiket_pp), rab_id (rab_tpp), total_tpp/total_keseluruhan (rab) dihapus.
-- 2. Surat Pernyataan Perjalanan Dinas Mutasi/Pindah (dibuat karyawan di form SPPD):
--    pengajuan_sppd.no_telp, rumah_dinas, pernyataan_pada;
--    pengajuan_keluarga: semua anggota KK + anak_ke, status_anggota, ikut_pindah, ket_pindah
--    (status Ditolak = tidak ditanggung: anak usia >= 25 th atau anak ke-4 dst.).
--    bawa_keluarga = ada anggota yang ikut pindah.
-- 3. Syarat Tiket PP (dijaga trigger): SPPD sudah diajukan & tidak ada anggota keluarga ikut pindah;
--    Tiket PP pertama maks. 7 hari setelah SPPD diajukan (pengajuan_sppd.batas_tpp), setelah itu 1x per triwulan.
-- 4. Tahap "Pesan tiket" (OAD) untuk Tiket PP dipesankan kantor: tiket_pp.tahap_hcis + posisi = 'oad'.
-- ============================================================

-- ---------- 1. TIKET PP TERPISAH ----------
drop index if exists tiket_pp_satu_gabung;
alter table tiket_pp drop column if exists gabung;
alter table rab_tpp  drop column if exists rab_id;
alter table rab      drop column if exists total_keseluruhan;
alter table rab      drop constraint if exists rab_total_tpp_check;
alter table rab      drop column if exists total_tpp;

-- ---------- 2. SURAT PERNYATAAN ----------
alter table pengajuan_sppd add column if not exists no_telp text;
alter table pengajuan_sppd drop constraint if exists pengajuan_sppd_no_telp_check;
alter table pengajuan_sppd add constraint pengajuan_sppd_no_telp_check check (no_telp is null or no_telp ~ '^\+?[0-9]{9,15}$');
alter table pengajuan_sppd add column if not exists rumah_dinas boolean;          -- menggunakan fasilitas Rumah Dinas
alter table pengajuan_sppd add column if not exists pernyataan_pada timestamptz;  -- karyawan menyatakan data benar & mengirim Surat Pernyataan

alter table pengajuan_keluarga add column if not exists anak_ke int check (anak_ke is null or anak_ke > 0);   -- urutan lahir (Anak 1, 2, 3, ...)
alter table pengajuan_keluarga add column if not exists status_anggota text;
alter table pengajuan_keluarga drop constraint if exists pengajuan_keluarga_status_anggota_check;
alter table pengajuan_keluarga add constraint pengajuan_keluarga_status_anggota_check
  check (status_anggota is null or status_anggota in ('Nikah','Kerja','Mahasiswa','SLTA','SMP','SD','TK'));
alter table pengajuan_keluarga add column if not exists ikut_pindah boolean not null default false;
alter table pengajuan_keluarga add column if not exists ket_pindah text;          -- keterangan waktu kepindahan (opsional)
alter table pengajuan_keluarga drop constraint if exists pengajuan_keluarga_ikut_check;
alter table pengajuan_keluarga add constraint pengajuan_keluarga_ikut_check check (not (ikut_pindah and status = 'Ditolak'));

-- KK dummy untuk Agus (11302): istri + 1 anak (tidak ikut pindah di skenario demo)
insert into keluarga (id, npp, nik, nama, hubungan, tanggal_lahir) values
 (10,'11302','3525015208960003','Rahma Lestari','Istri','1996-08-12'),
 (11,'11302','3525011703210002','Fikri Salim',  'Anak', '2021-03-17')
on conflict (id) do update set npp=excluded.npp, nik=excluded.nik, nama=excluded.nama, hubungan=excluded.hubungan, tanggal_lahir=excluded.tanggal_lahir;
select setval(pg_get_serial_sequence('keluarga','id'), (select max(id) from keluarga));

-- ---------- 3. SYARAT & BATAS WAKTU TIKET PP ----------
alter table pengajuan_sppd drop column if exists batas_tpp;
alter table pengajuan_sppd add column batas_tpp date generated always as
  (case when not bawa_keluarga then diajukan_pada + 7 end) stored;   -- Tiket PP pertama paling lambat 7 hari setelah SPPD diajukan

create or replace function tiket_pp_syarat() returns trigger
language plpgsql security definer set search_path = public as $$
declare p record;
begin
  select bawa_keluarga, status, diajukan_pada, batas_tpp into p from pengajuan_sppd where id = new.pengajuan_id;
  if not found or p.status = 'Draft' or p.diajukan_pada is null then
    raise exception 'Ajukan SPPD Mutasi terlebih dahulu.';
  end if;
  if p.bawa_keluarga then
    raise exception 'Tiket PP hanya untuk karyawan yang tidak membawa anggota keluarga pindah.';
  end if;
  -- Tiket PP pertama: maks. 7 hari setelah SPPD diajukan (kalau lewat, bisa lagi di triwulan berikutnya)
  if not exists (select 1 from tiket_pp t where t.pengajuan_id = new.pengajuan_id and t.status <> 'Ditolak' and t.id is distinct from new.id)
     and new.diajukan_pada > p.batas_tpp
     and new.tahun = extract(year from p.diajukan_pada) and new.triwulan = extract(quarter from p.diajukan_pada) then
    raise exception 'Batas pengajuan Tiket PP pertama (%) sudah lewat.', to_char(p.batas_tpp, 'DD-MM-YYYY');
  end if;
  return new;
end $$;
drop trigger if exists tiket_pp_syarat on tiket_pp;
create trigger tiket_pp_syarat before insert on tiket_pp for each row execute function tiket_pp_syarat();

-- ---------- 4. TAHAP "PESAN TIKET" (OAD) ----------
alter table tiket_pp drop constraint if exists tiket_pp_tahap_hcis_check;
alter table tiket_pp add constraint tiket_pp_tahap_hcis_check check (tahap_hcis in
  ('Diterima','Cek kelengkapan','Pesan tiket','Susun RAB','Approval Dept Head HCIS',
   'Terima RAB','Buat PR','Terima PR','Buat PO & GR','Buat Nota Dinas','Approval Group Head','Diserahkan ke ATA'));
alter table tiket_pp drop column if exists posisi;
alter table tiket_pp add column posisi text generated always as (case
  when tahap_hcis in ('Diterima','Cek kelengkapan','Susun RAB','Approval Dept Head HCIS') then 'hcis'
  when tahap_hcis in ('Pesan tiket','Terima RAB','Buat PR','Buat Nota Dinas','Approval Group Head') then 'oad'
  when tahap_hcis in ('Terima PR','Buat PO & GR') then 'pfa'
  else 'ata' end) stored;

-- ---------- 5. CHECKLIST TIKET PP: SURAT PERNYATAAN ----------
alter table checklist_kelengkapan drop constraint if exists checklist_kelengkapan_item_check;
alter table checklist_kelengkapan add constraint checklist_kelengkapan_item_check check (item in
  ('form','sk','kk','rekening','sekolah_asal','sekolah_baru',                                -- SPPD
   'form_tpp','form_sppd','surat_pernyataan','tiket_pp','tagihan_travel'));                 -- Tiket PP (+ sk, kk, rekening)
