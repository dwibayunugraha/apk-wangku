-- ================================================================
-- WANGKU — RESET TIMEZONE DATABASE
-- Pakai ini kalau database sempat di-set ke Asia/Jakarta.
--
-- Untuk mode waktu lokal user/device:
-- - Database menyimpan timestamptz sebagai waktu absolut.
-- - App menampilkan timestamp dengan .toLocal() sesuai timezone device user.
-- - Kolom transaksi "date" dikirim sebagai YYYY-MM-DD dari date picker user.
-- ================================================================

alter database postgres reset timezone;
reset timezone;

show timezone;
select now() as current_timestamp, current_date as current_date;
