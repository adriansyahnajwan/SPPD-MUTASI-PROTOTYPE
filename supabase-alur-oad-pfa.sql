-- ============================================================
-- SPPD Mutasi JM-Click · Alur baru: HCIS → OAD → PFA → OAD → ATA
-- Jalankan SETELAH supabase-tpp3-titik.sql, lalu jalankan ulang supabase-reset-demo.sql.
-- Cara pakai: Supabase > SQL Editor > New query > paste semua > Run
-- Aman dijalankan ulang.
--
-- Alur (berlaku untuk SPPD Mutasi dan Tiket PP), disimpan di kolom tahap_hcis
-- (nama kolom dipertahankan; isinya sekarang tahap seluruh alur):
--   HCIS : Diterima → Cek kelengkapan → Susun RAB → Approval Dept Head HCIS (lalu "Kirim RAB ke OAD")
--   OAD  : Terima RAB → Buat PR (lalu "Kirim ke PFA")
--   PFA  : Terima PR → Buat PO & GR (lalu "Kirim ke OAD")
--   OAD  : Buat Nota Dinas (TPP: + Permohonan Penggantian Biaya) → Approval Group Head (lalu "Kirim ke ATA")
--   Selesai di HCS: Diserahkan ke ATA
-- Kolom baru "posisi" (otomatis dari tahap): hcis / oad / pfa / ata = siapa yang sedang memegang berkas.
-- Status SPPD karyawan: Diajukan → Verifikasi HCS → Proses Pengadaan → Proses Accounting & Tax → Selesai.
-- Status Tiket PP karyawan tidak berubah (Diajukan / Diproses / Selesai / Ditolak).
--
-- Role baru: pfa (Procurement & Fixed Asset). Akun OAD (Rudi Hartono, 30045) sudah ada sejak Tahap 4.
-- Semua data dummy. Password akun baru = password demo yang sama (terisi otomatis di halaman login).
-- ============================================================

-- ---------- 1. KARYAWAN & AKUN OAD / PFA ----------
insert into karyawan (npp, nama, unit, jabatan, level, grade, kantor_kode, kampung_halaman, no_rekening_payroll, file_kk) values
 ('30045','Rudi Hartono','Office Administration','Staf OAD','5','BOD-4','jkt',null,'(data payroll)','kk/KK-30045.pdf'),
 ('50021','Andi Prasetyo','Procurement & Fixed Asset','Staf PFA','5','BOD-4','jkt',null,'(data payroll)','kk/KK-50021.pdf')
on conflict (npp) do update set nama=excluded.nama, unit=excluded.unit, jabatan=excluded.jabatan;

alter table akun drop constraint if exists akun_role_check;
alter table akun add constraint akun_role_check check (role in ('karyawan','hcis','dept_head_hcis','oad','group_head','pfa','ata'));
insert into akun (npp, role, aktif, login_terakhir) values
 ('30045','oad',true,'2026-11-24 07:55+07'),
 ('50021','pfa',true,'2026-11-24 08:10+07')
on conflict (npp) do update set role=excluded.role, aktif=true;

-- User login (Supabase Auth) untuk akun yang belum punya: email internal <npp>@jmclick.test
create extension if not exists pgcrypto with schema extensions;
insert into auth.users (instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
                        raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
                        confirmation_token, recovery_token, email_change_token_new, email_change)
select '00000000-0000-0000-0000-000000000000', gen_random_uuid(), 'authenticated', 'authenticated',
       a.npp || '@jmclick.test', extensions.crypt('contoh123', extensions.gen_salt('bf')), now(),
       '{"provider":"email","providers":["email"]}'::jsonb, jsonb_build_object('npp', a.npp), now(), now(),
       '', '', '', ''
from akun a
where not exists (select 1 from auth.users u where u.email = a.npp || '@jmclick.test');

insert into auth.identities (id, user_id, provider_id, identity_data, provider, last_sign_in_at, created_at, updated_at)
select gen_random_uuid(), u.id, u.id::text,
       jsonb_build_object('sub', u.id::text, 'email', u.email, 'email_verified', true),
       'email', now(), now(), now()
from auth.users u
where u.email like '%@jmclick.test'
  and not exists (select 1 from auth.identities i where i.user_id = u.id);

-- ---------- 2. FUNGSI ROLE ----------
-- HCS / pemroses (boleh memproses berkas): HCIS, Dept Head HCIS, OAD, Group Head, PFA
create or replace function is_hcs() returns boolean
language sql stable security definer set search_path = public as $$
  select coalesce(auth_role() in ('hcis','dept_head_hcis','oad','group_head','pfa'), false);
$$;
-- Staf (boleh melihat semua): pemroses + ATA
create or replace function is_staff() returns boolean
language sql stable security definer set search_path = public as $$
  select coalesce(auth_role() in ('hcis','dept_head_hcis','oad','group_head','pfa','ata'), false);
$$;

-- ---------- 3. TAHAP ALUR & STATUS ----------
-- Tahap lama yang tidak dipakai lagi dipetakan ke tahap baru yang setara
alter table pengajuan_sppd drop constraint if exists pengajuan_sppd_tahap_hcis_check;
alter table tiket_pp       drop constraint if exists tiket_pp_tahap_hcis_check;
update pengajuan_sppd set tahap_hcis = case tahap_hcis
  when 'Buat PR' then 'Terima RAB' when 'Approval OAD & Group Head' then 'Terima PR' when 'Serahkan ke ATA' then 'Buat Nota Dinas' else tahap_hcis end
 where tahap_hcis in ('Buat PR','Approval OAD & Group Head','Serahkan ke ATA');
update tiket_pp set tahap_hcis = case tahap_hcis
  when 'Buat PR' then 'Terima RAB' when 'Approval OAD & Group Head' then 'Terima PR' when 'Serahkan ke ATA' then 'Buat Nota Dinas' else tahap_hcis end
 where tahap_hcis in ('Buat PR','Approval OAD & Group Head','Serahkan ke ATA');

alter table pengajuan_sppd add constraint pengajuan_sppd_tahap_hcis_check check (tahap_hcis in
  ('Diterima','Cek kelengkapan','Susun RAB','Approval Dept Head HCIS',
   'Terima RAB','Buat PR','Terima PR','Buat PO & GR','Buat Nota Dinas','Approval Group Head','Diserahkan ke ATA'));
alter table tiket_pp add constraint tiket_pp_tahap_hcis_check check (tahap_hcis in
  ('Diterima','Cek kelengkapan','Susun RAB','Approval Dept Head HCIS',
   'Terima RAB','Buat PR','Terima PR','Buat PO & GR','Buat Nota Dinas','Approval Group Head','Diserahkan ke ATA'));

alter table pengajuan_sppd drop constraint if exists pengajuan_sppd_status_check;
alter table pengajuan_sppd add constraint pengajuan_sppd_status_check check (status in
  ('Draft','Diajukan','Verifikasi HCS','Proses Pengadaan','Proses Accounting & Tax','Selesai','Ditolak'));
update pengajuan_sppd set status = 'Proses Pengadaan'
 where status = 'Verifikasi HCS' and tahap_hcis in ('Terima RAB','Buat PR','Terima PR','Buat PO & GR','Buat Nota Dinas','Approval Group Head');

-- Siapa yang sedang memegang berkas (dipakai antrean OAD / PFA)
alter table pengajuan_sppd drop column if exists posisi;
alter table pengajuan_sppd add column posisi text generated always as (case
  when tahap_hcis in ('Diterima','Cek kelengkapan','Susun RAB','Approval Dept Head HCIS') then 'hcis'
  when tahap_hcis in ('Terima RAB','Buat PR','Buat Nota Dinas','Approval Group Head') then 'oad'
  when tahap_hcis in ('Terima PR','Buat PO & GR') then 'pfa'
  else 'ata' end) stored;
alter table tiket_pp drop column if exists posisi;
alter table tiket_pp add column posisi text generated always as (case
  when tahap_hcis in ('Diterima','Cek kelengkapan','Susun RAB','Approval Dept Head HCIS') then 'hcis'
  when tahap_hcis in ('Terima RAB','Buat PR','Buat Nota Dinas','Approval Group Head') then 'oad'
  when tahap_hcis in ('Terima PR','Buat PO & GR') then 'pfa'
  else 'ata' end) stored;

-- ---------- 4. APPROVAL: RAB (Dept Head HCIS) & Nota Dinas (Group Head) + siapa yang mencatat ----------
alter table approval drop constraint if exists approval_objek_check;
alter table approval add constraint approval_objek_check check (objek in ('RAB','PR','ND'));   -- PR: data lama
alter table approval add column if not exists dicatat_oleh text references karyawan(npp);      -- NPP yang menekan tombol
alter table approval add column if not exists dicatat_role text;                                -- role pencatat
alter table approval drop constraint if exists approval_dicatat_role_check;
alter table approval add constraint approval_dicatat_role_check check (dicatat_role is null or dicatat_role in ('hcis','dept_head_hcis','oad','group_head','pfa'));
update approval set dicatat_oleh = coalesce(dicatat_oleh, approver_npp), dicatat_role = coalesce(dicatat_role, peran);

-- ---------- 5. DOKUMEN PENGADAAN: role pembuat ----------
alter table dokumen_pengadaan add column if not exists dibuat_role text;
update dokumen_pengadaan d set dibuat_role = coalesce(d.dibuat_role, (select a.role from akun a where a.npp = d.dibuat_oleh), 'hcis');
alter table dokumen_pengadaan alter column dibuat_role set not null;
alter table dokumen_pengadaan drop constraint if exists dokumen_pengadaan_dibuat_role_check;
alter table dokumen_pengadaan add constraint dokumen_pengadaan_dibuat_role_check check (dibuat_role in ('hcis','oad','pfa'));

-- ---------- 6. HAK AKSES ----------
-- Dokumen pengadaan: pembuat dicatat sesuai akun yang login (NPP & role tidak bisa dipalsukan)
drop policy if exists "kelola pengadaan" on dokumen_pengadaan;
drop policy if exists "buat pengadaan"   on dokumen_pengadaan;
drop policy if exists "ubah pengadaan"   on dokumen_pengadaan;
drop policy if exists "hapus pengadaan"  on dokumen_pengadaan;
create policy "buat pengadaan"  on dokumen_pengadaan for insert to authenticated
  with check (is_hcs() and dibuat_oleh = auth_npp() and dibuat_role = auth_role());
create policy "ubah pengadaan"  on dokumen_pengadaan for update to authenticated using (is_hcs()) with check (is_hcs());
create policy "hapus pengadaan" on dokumen_pengadaan for delete to authenticated using (is_hcs());

-- Approval: pencatat = akun yang login
drop policy if exists "kelola approval" on approval;
create policy "kelola approval" on approval for all to authenticated
  using (is_hcs()) with check (is_hcs() and dicatat_oleh = auth_npp() and dicatat_role = auth_role());

notify pgrst, 'reload schema';
