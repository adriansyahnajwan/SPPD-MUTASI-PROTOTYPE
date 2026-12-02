-- ============================================================
-- SPPD Mutasi JM-Click · PO & GR diunggah PFA + timeline proses untuk karyawan
-- Jalankan SETELAH supabase-alur-oad-pfa.sql, lalu jalankan ulang supabase-reset-demo.sql.
-- Cara pakai: Supabase > SQL Editor > New query > paste semua > Run
-- Aman dijalankan ulang. Semua data dummy.
--
-- 1. dokumen_pengadaan: PO & GR dibuat di SAP lalu diunggah PFA ke JM-Click.
--    Nomor, tanggal posting, dan nilai diisi PFA; file disimpan sebagai link (path_storage)
--    + nama_file, ukuran_kb, diunggah_pada. Pengunggah = dibuat_oleh / dibuat_role.
-- 2. riwayat_status: selain perubahan status, mencatat tiap langkah proses (jenis = 'tahap')
--    dan approval (jenis = 'approval'), plus petugas yang memproses.
--    petugas_nama & petugas_unit diisi otomatis dari tabel karyawan (trigger), supaya
--    karyawan bisa melihat nama petugas tanpa akses ke data karyawan lain.
-- ============================================================

-- ---------- 1. DOKUMEN PENGADAAN: file unggahan ----------
alter table dokumen_pengadaan add column if not exists nama_file     text;
alter table dokumen_pengadaan add column if not exists ukuran_kb     int;
alter table dokumen_pengadaan add column if not exists diunggah_pada timestamptz;
alter table dokumen_pengadaan drop constraint if exists dokumen_pengadaan_ukuran_kb_check;
alter table dokumen_pengadaan add constraint dokumen_pengadaan_ukuran_kb_check check (ukuran_kb is null or (ukuran_kb > 0 and ukuran_kb <= 10240));   -- maks 10 MB

-- ---------- 2. RIWAYAT STATUS: langkah proses + petugas ----------
alter table riwayat_status add column if not exists jenis text not null default 'status';
alter table riwayat_status drop constraint if exists riwayat_status_jenis_check;
alter table riwayat_status add constraint riwayat_status_jenis_check check (jenis in ('status','tahap','approval'));
alter table riwayat_status add column if not exists petugas_npp  text references karyawan(npp);   -- yang memproses (approval: pejabat penyetuju)
alter table riwayat_status add column if not exists petugas_nama text;                              -- diisi trigger
alter table riwayat_status add column if not exists petugas_unit text;                              -- diisi trigger

create or replace function riwayat_isi_petugas() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  new.petugas_npp := coalesce(new.petugas_npp, new.oleh_npp);
  select k.nama, k.unit into new.petugas_nama, new.petugas_unit from karyawan k where k.npp = new.petugas_npp;
  return new;
end $$;
drop trigger if exists riwayat_petugas on riwayat_status;
create trigger riwayat_petugas before insert on riwayat_status
  for each row execute function riwayat_isi_petugas();

-- Lengkapi data lama
update riwayat_status r set petugas_npp = coalesce(r.petugas_npp, r.oleh_npp) where r.petugas_npp is null;
update riwayat_status r set petugas_nama = k.nama, petugas_unit = k.unit
  from karyawan k where k.npp = r.petugas_npp and r.petugas_nama is null;

notify pgrst, 'reload schema';
