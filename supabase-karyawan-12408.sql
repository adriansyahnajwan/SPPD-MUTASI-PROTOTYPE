-- ============================================================
-- SPPD Mutasi JM-Click · Karyawan baru: Teguh Wicaksono (NPP 12408, BOD-1)
-- Baru menerima SK Mutasi di JM-Click, BELUM ada transaksi apa pun.
-- Jalankan SETELAH semua file SQL sebelumnya, lalu jalankan ulang supabase-reset-demo.sql
-- (reset_demo() mengisi notifikasi "SK Mutasi terbit" untuk NPP 12408).
-- Aman dijalankan ulang. Semua data DUMMY (nama, NIK, nomor fiktif).
-- Cara pakai: Supabase > SQL Editor > New query > paste semua > Run
-- ============================================================

-- 1. Data karyawan (master). Jabatan saat ini = jabatan lama di SK.
insert into karyawan (npp, nama, unit, jabatan, level, grade, kantor_kode, kampung_halaman, no_rekening_payroll, file_kk) values
 ('12408','Teguh Wicaksono','Divisi Operasi','Group Head Operasi','2','BOD-1','jkt','Kota Malang, Jawa Timur','(data payroll)','kk/KK-12408.pdf')
on conflict (npp) do update set nama=excluded.nama, unit=excluded.unit, jabatan=excluded.jabatan, level=excluded.level, grade=excluded.grade,
  kantor_kode=excluded.kantor_kode, kampung_halaman=excluded.kampung_halaman, file_kk=excluded.file_kk;

-- 2. SK Mutasi: Kantor Pusat (Jakarta Timur) -> Kantor Cabang Surabaya (770 km jalur darat)
insert into sk_mutasi (no_sk, npp, tanggal_sk, tanggal_efektif, kantor_asal, kantor_tujuan, jabatan_lama, jabatan_baru, file_sk) values
 ('SK-MUT/0478/DIR/XII/2026','12408','2026-12-01','2027-01-04','jkt','sby','Group Head Operasi','General Manager Cabang Surabaya','sk/SK-MUT-0478.pdf')
on conflict (no_sk) do update set npp=excluded.npp, tanggal_sk=excluded.tanggal_sk, tanggal_efektif=excluded.tanggal_efektif,
  kantor_asal=excluded.kantor_asal, kantor_tujuan=excluded.kantor_tujuan, jabatan_lama=excluded.jabatan_lama, jabatan_baru=excluded.jabatan_baru, file_sk=excluded.file_sk;

-- 3. Kartu Keluarga: istri + 2 anak (NIK 16 digit; perempuan: tanggal lahir + 40)
insert into keluarga (id, npp, nik, nama, hubungan, tanggal_lahir) values
 (7,'12408','3175045403820006','Ratna Kusumawati','Istri','1982-03-14'),
 (8,'12408','3175042207100003','Bima Wicaksono',  'Anak', '2010-07-22'),
 (9,'12408','3175044511140004','Laras Wicaksono', 'Anak', '2014-11-05')
on conflict (id) do update set npp=excluded.npp, nik=excluded.nik, nama=excluded.nama, hubungan=excluded.hubungan, tanggal_lahir=excluded.tanggal_lahir;
select setval(pg_get_serial_sequence('keluarga','id'), (select max(id) from keluarga));

-- 4. Jarak kantor baru -> domisili (untuk Tiket PP kalau tidak membawa keluarga)
insert into jarak_domisili (kantor_kode, domisili, jarak_km, sumber, dicek_pada) values
 ('sby','Kota Malang, Jawa Timur',94.0,'Google Maps (snapshot)','2026-11-16 14:15+07')
on conflict (kantor_kode, domisili) do update set jarak_km=excluded.jarak_km;

-- 5. Akun JM-Click (role karyawan) + user login Supabase Auth (<npp>@jmclick.test, password demo contoh123)
insert into akun (npp, role, aktif, login_terakhir) values
 ('12408','karyawan',true,null)
on conflict (npp) do update set role=excluded.role, aktif=true;

create extension if not exists pgcrypto with schema extensions;
insert into auth.users (instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
                        raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
                        confirmation_token, recovery_token, email_change_token_new, email_change)
select '00000000-0000-0000-0000-000000000000', gen_random_uuid(), 'authenticated', 'authenticated',
       a.npp || '@jmclick.test', extensions.crypt('contoh123', extensions.gen_salt('bf')), now(),
       '{"provider":"email","providers":["email"]}'::jsonb, jsonb_build_object('npp', a.npp), now(), now(),
       '', '', '', ''
from akun a
where a.npp = '12408'
  and not exists (select 1 from auth.users u where u.email = a.npp || '@jmclick.test');

insert into auth.identities (id, user_id, provider_id, identity_data, provider, last_sign_in_at, created_at, updated_at)
select gen_random_uuid(), u.id, u.id::text,
       jsonb_build_object('sub', u.id::text, 'email', u.email, 'email_verified', true),
       'email', now(), now(), now()
from auth.users u
where u.email = '12408@jmclick.test'
  and not exists (select 1 from auth.identities i where i.user_id = u.id);
