-- ============================================================
-- Revisi per role (aman diulang). Jalankan setelah supabase-pernyataan-pesan-tiket.sql,
-- lalu jalankan ulang supabase-reset-demo.sql.
--  1. karyawan.no_hp (No. Tel./HP dari data karyawan, read-only di form & Surat Pernyataan)
--  2. pengajuan_keluarga.status_anggota dihapus (pilihan Status Nikah/Kerja/... tidak dipakai lagi)
--  3. pengajuan_sppd.acc_atasan_pada (ACC atasan langsung atas Surat Pernyataan, simulasi)
-- ============================================================

-- 1. No. HP karyawan (data dummy)
alter table karyawan add column if not exists no_hp text;
alter table karyawan drop constraint if exists karyawan_no_hp_check;
alter table karyawan add constraint karyawan_no_hp_check check (no_hp is null or no_hp ~ '^\+?[0-9]{9,15}$');
update karyawan set no_hp = '0812000' || npp where no_hp is null;

-- 2. Status anggota keluarga tidak dipakai lagi
alter table pengajuan_keluarga drop constraint if exists pengajuan_keluarga_status_anggota_check;
alter table pengajuan_keluarga drop column if exists status_anggota;

-- 3. ACC atasan langsung atas Surat Pernyataan (wajib sebelum SPPD dikirim)
alter table pengajuan_sppd add column if not exists acc_atasan_pada timestamptz;

-- Cek hasil
select npp, nama, no_hp from karyawan order by npp;
