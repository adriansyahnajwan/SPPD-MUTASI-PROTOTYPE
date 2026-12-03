-- ============================================================
-- SPPD Mutasi JM-Click · Revisi besar (Bagian 1–4)
-- Jalankan SETELAH semua file SQL sebelumnya (… → supabase-karyawan-12408.sql),
-- lalu jalankan ulang supabase-reset-demo.sql. Aman dijalankan ulang.
-- Cara pakai: Supabase > SQL Editor > New query > paste semua > Run
--
-- 1. Tiket PP pertama digabung ke pengajuan SPPD Mutasi
--    - tiket_pp.gabung      : TPP pertama yang diajukan bersama SPPD (1 per pengajuan), diproses dalam kasus SPPD
--    - rab_tpp.rab_id       : RAB Tiket PP gabung = halaman 2 dari RAB SPPD (nomor sama)
--    - rab.total_tpp        : porsi Tiket PP; rab.total_keseluruhan = total SPPD + total_tpp (nilai PR/PO/GR/ND)
--    - pengajuan_sppd.batas_tpp dihapus (aturan "TPP pertama maks. 7 hari" tidak dipakai lagi)
-- 2. Surat Perintah (Dokumen A) & Surat Permohonan Perjalanan Dinas Pindah (Dokumen B) + Penetapan Group Head
--    - tabel surat_perjalanan (1 baris per pengajuan SPPD); nomor EB.HM.03.02.xxxx dibuat fungsi next_no_surat()
--    - Dokumen A dibuat otomatis (trigger) saat SPPD diajukan
-- 3. Approval: objek PB (Dept Head + Group Head) dan SPD (Dokumen B: Dept Head, lalu Penetapan Group Head)
-- 4. Paket dokumen ATA (dokumen_pengadaan jenis PAKET) + Supabase Storage bucket "dokumen" (privat)
-- ============================================================

-- ---------- 1. TIKET PP GABUNG ----------
alter table tiket_pp add column if not exists gabung boolean not null default false;
drop index if exists tiket_pp_satu_gabung;
create unique index tiket_pp_satu_gabung on tiket_pp (pengajuan_id) where gabung;

alter table rab_tpp add column if not exists rab_id bigint unique references rab(id) on delete cascade;

alter table rab add column if not exists total_tpp bigint not null default 0;
alter table rab drop constraint if exists rab_total_tpp_check;
alter table rab add constraint rab_total_tpp_check check (total_tpp >= 0);
alter table rab drop column if exists total_keseluruhan;
alter table rab add column total_keseluruhan bigint generated always as
  (jumlah_orang * jumlah_hari * tarif_harian + pengepakan + sewa + penginapan + bantuan_sekolah + total_tpp) stored;

alter table pengajuan_sppd drop column if exists batas_tpp;

-- ---------- 2. SURAT PERINTAH & SURAT PERMOHONAN PERJALANAN DINAS PINDAH ----------
create table if not exists surat_perjalanan (
  pengajuan_id      bigint primary key references pengajuan_sppd(id) on delete cascade,
  no_perintah       text unique,                 -- Dokumen A: Surat Perintah Perjalanan Dinas Pindah
  tgl_perintah      date,
  no_permohonan     text unique,                 -- Dokumen B: Surat Permohonan Melakukan Perjalanan Dinas Pindah
  tgl_permohonan    date,
  lama_hari         int  not null default 5 check (lama_hari > 0),   -- ikut jumlah hari di RAB
  kode_akun         text not null default '1000HO0804',              -- sama dengan RAB (dummy)
  dh_setuju_pada    timestamptz,                 -- ACC Dept Head HCIS (Dokumen B)
  no_penetapan      text unique,                 -- Penetapan Pejabat Yang Berwenang (Group Head HCS)
  tgl_penetapan     date,
  keputusan         text check (keputusan in ('Setuju','Tidak Setuju')),
  catatan_penetapan text,
  ditetapkan_pada   timestamptz,                 -- tanda tangan Group Head (Dokumen A & B)
  dibuat_pada       timestamptz not null default now()
);

-- Nomor EB.HM.03.02.xxxx, berurutan per jenis: A (Surat Perintah) mulai 1001, B (Surat Permohonan) 2001, P (Penetapan) 3001
create or replace function next_no_surat(jenis text) returns text
language plpgsql stable security definer set search_path = public as $$
declare n int; f int;
begin
  f := case jenis when 'A' then 1000 when 'B' then 2000 else 3000 end;
  select coalesce(max(right(x,4)::int), f) + 1 into n from (
    select case jenis when 'A' then no_perintah when 'B' then no_permohonan else no_penetapan end as x from surat_perjalanan
  ) s where x like 'EB.HM.03.02.%';
  return 'EB.HM.03.02.' || lpad(greatest(n, f + 1)::text, 4, '0');
end $$;
revoke all on function next_no_surat(text) from public, anon;
grant execute on function next_no_surat(text) to authenticated;

-- Dokumen A dibuat sistem saat SPPD diajukan (karyawan tidak bisa menulis tabel ini)
create or replace function surat_perintah_otomatis() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  insert into surat_perjalanan (pengajuan_id, no_perintah, tgl_perintah)
  values (new.id, next_no_surat('A'), coalesce(new.diajukan_pada, current_date))
  on conflict (pengajuan_id) do nothing;
  return new;
end $$;
drop trigger if exists surat_perintah_otomatis on pengajuan_sppd;
create trigger surat_perintah_otomatis after insert on pengajuan_sppd
  for each row execute function surat_perintah_otomatis();

alter table surat_perjalanan enable row level security;
drop policy if exists "baca surat"   on surat_perjalanan;
drop policy if exists "kelola surat" on surat_perjalanan;
create policy "baca surat"   on surat_perjalanan for select to authenticated using (is_staff() or own_pengajuan(pengajuan_id));
create policy "kelola surat" on surat_perjalanan for all    to authenticated using (is_hcs()) with check (is_hcs());
revoke all on surat_perjalanan from anon;
grant select, insert, update, delete on surat_perjalanan to authenticated;

-- Pengajuan yang sudah ada: buat Dokumen A kalau belum ada
insert into surat_perjalanan (pengajuan_id, no_perintah, tgl_perintah)
select p.id, null, p.diajukan_pada from pengajuan_sppd p
where not exists (select 1 from surat_perjalanan s where s.pengajuan_id = p.id);
do $$
declare r record;
begin
  for r in select pengajuan_id from surat_perjalanan where no_perintah is null order by pengajuan_id loop
    update surat_perjalanan set no_perintah = next_no_surat('A') where pengajuan_id = r.pengajuan_id;
  end loop;
end $$;

-- ---------- 3. APPROVAL: PB & SPD ----------
alter table approval drop constraint if exists approval_objek_check;
alter table approval add constraint approval_objek_check check (objek in ('RAB','PR','ND','PB','SPD'));

-- ---------- 4. PAKET DOKUMEN ATA + STORAGE ----------
alter table dokumen_pengadaan drop constraint if exists dokumen_pengadaan_jenis_check;
alter table dokumen_pengadaan add constraint dokumen_pengadaan_jenis_check check (jenis in ('PR','PO','GR','ND','PB','PAKET'));
alter table dokumen_pengadaan drop constraint if exists dokumen_pengadaan_ukuran_kb_check;
alter table dokumen_pengadaan add constraint dokumen_pengadaan_ukuran_kb_check
  check (ukuran_kb is null or (ukuran_kb > 0 and (ukuran_kb <= 10240 or jenis = 'PAKET')));   -- unggahan maks 10 MB; paket ATA boleh lebih

-- Bucket privat untuk semua file (unggahan karyawan/HCIS/PFA + paket PDF ATA).
-- Path: <npp karyawan>/<sppd|tpp|pengadaan|paket>/<nomor>/<file>
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('dokumen', 'dokumen', false, 52428800, array['application/pdf','image/jpeg','image/png'])
on conflict (id) do update set public = false, file_size_limit = excluded.file_size_limit, allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists "dokumen baca"   on storage.objects;
drop policy if exists "dokumen unggah" on storage.objects;
drop policy if exists "dokumen ubah"   on storage.objects;
-- Karyawan: hanya folder NPP-nya sendiri; staf (HCIS/OAD/PFA/ATA) membaca semua; pemroses (HCS) boleh mengunggah ke folder mana pun
create policy "dokumen baca" on storage.objects for select to authenticated
  using (bucket_id = 'dokumen' and (public.is_staff() or (storage.foldername(name))[1] = public.auth_npp()));
create policy "dokumen unggah" on storage.objects for insert to authenticated
  with check (bucket_id = 'dokumen' and (public.is_hcs() or (storage.foldername(name))[1] = public.auth_npp()));
create policy "dokumen ubah" on storage.objects for update to authenticated
  using (bucket_id = 'dokumen' and (public.is_hcs() or (storage.foldername(name))[1] = public.auth_npp()))
  with check (bucket_id = 'dokumen' and (public.is_hcs() or (storage.foldername(name))[1] = public.auth_npp()));
