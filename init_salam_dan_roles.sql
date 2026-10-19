-- ============================================================================
-- PROYEK 1 / UTS MANAJEMEN BASIS DATA (20100470501024)
-- Nama Mahasiswa : Rio Alfian
-- NIM            : 1247050145 (Port Eksternal Postgres: 22145 | pgAdmin: 44145)
-- Semester/Kelas : V / D - Teknik Informatika
-- Dosen Pengampu : Wildan Budiawan Z, S.T., M.Kom
-- ============================================================================

-- ============================================================================
-- BAGIAN 1 (SOAL 3): PEMBUATAN SKEMA SALAM & TABEL MAHASISWAS DENGAN CONSTRAINT
-- ============================================================================

CREATE SCHEMA IF NOT EXISTS SALAM;
SET search_path TO SALAM, public;

-- Definisi Tabel SALAM.mahasiswas dengan Primary Key, Unique Constraint, dan Check Constraint
CREATE TABLE IF NOT EXISTS SALAM.mahasiswas (
    nim              CHAR(10)      NOT NULL,
    nik              CHAR(16)      NOT NULL,
    nama_lengkap     VARCHAR(120)  NOT NULL,
    email            VARCHAR(100)  NOT NULL,
    angkatan         INTEGER       NOT NULL,
    semester         INTEGER       NOT NULL DEFAULT 5,
    total_sks        INTEGER       NOT NULL DEFAULT 0,
    ipk              NUMERIC(3, 2) NOT NULL DEFAULT 0.00,
    status_akademik  VARCHAR(20)   NOT NULL DEFAULT 'Aktif',
    created_at       TIMESTAMPTZ   NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at       TIMESTAMPTZ   NOT NULL DEFAULT CURRENT_TIMESTAMP,

    -- 1. Primary Key Constraint
    CONSTRAINT pk_mahasiswas_nim PRIMARY KEY (nim),

    -- 2. Unique Constraints (Email & NIK tidak boleh duplikat)
    CONSTRAINT uq_mahasiswas_email UNIQUE (email),
    CONSTRAINT uq_mahasiswas_nik   UNIQUE (nik),

    -- 3. Check Constraints (Validasi format NIM, NIK, rentang IPK, Semester, SKS, & Status)
    CONSTRAINT chk_mahasiswas_nim_digit  CHECK (nim ~ '^[0-9]{10}$'),
    CONSTRAINT chk_mahasiswas_nik_digit  CHECK (nik ~ '^[0-9]{16}$'),
    CONSTRAINT chk_mahasiswas_ipk_range  CHECK (ipk >= 0.00 AND ipk <= 4.00),
    CONSTRAINT chk_mahasiswas_semester   CHECK (semester BETWEEN 1 AND 14),
    CONSTRAINT chk_mahasiswas_sks_range  CHECK (total_sks >= 0 AND total_sks <= 160),
    CONSTRAINT chk_mahasiswas_status     CHECK (status_akademik IN ('Aktif', 'Cuti', 'Lulus', 'Non-Aktif'))
);

-- ============================================================================
-- BAGIAN 2 (FITUR PEMBEDA INDIVIDU):
-- 1) Tabel & Trigger Audit Otomatis Perubahan IPK/Status Akademik
-- 2) View Analitik Kelayakan Beasiswa & Predikat Akademik (untuk pengujian bi_dev)
-- ============================================================================

CREATE TABLE IF NOT EXISTS SALAM.log_audit_akademik (
    audit_id         SERIAL        PRIMARY KEY,
    nim              CHAR(10)      NOT NULL REFERENCES SALAM.mahasiswas(nim) ON DELETE CASCADE,
    ipk_lama         NUMERIC(3, 2),
    ipk_baru         NUMERIC(3, 2),
    selisih_ipk      NUMERIC(4, 2),
    status_lama      VARCHAR(20),
    status_baru      VARCHAR(20),
    diubah_oleh      VARCHAR(60)   NOT NULL DEFAULT CURRENT_USER,
    waktu_perubahan  TIMESTAMPTZ   NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE OR REPLACE FUNCTION SALAM.fn_catat_perubahan_akademik()
RETURNS TRIGGER AS $$
BEGIN
    IF (OLD.ipk IS DISTINCT FROM NEW.ipk) OR (OLD.status_akademik IS DISTINCT FROM NEW.status_akademik) THEN
        INSERT INTO SALAM.log_audit_akademik (
            nim, ipk_lama, ipk_baru, selisih_ipk, status_lama, status_baru, diubah_oleh, waktu_perubahan
        ) VALUES (
            NEW.nim,
            OLD.ipk,
            NEW.ipk,
            (NEW.ipk - OLD.ipk),
            OLD.status_akademik,
            NEW.status_akademik,
            CURRENT_USER,
            CURRENT_TIMESTAMP
        );
    END IF;
    NEW.updated_at := CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trg_audit_perubahan_akademik ON SALAM.mahasiswas;
CREATE TRIGGER trg_audit_perubahan_akademik
BEFORE UPDATE ON SALAM.mahasiswas
FOR EACH ROW
EXECUTE FUNCTION SALAM.fn_catat_perubahan_akademik();

-- View Analitik untuk memonitor predikat akademik dan kelayakan beasiswa
CREATE OR REPLACE VIEW SALAM.vw_monitoring_akademik AS
SELECT
    m.nim,
    m.nama_lengkap,
    m.email,
    m.angkatan,
    m.semester,
    m.total_sks,
    m.ipk,
    m.status_akademik,
    CASE
        WHEN m.ipk >= 3.51 THEN 'Dengan Pujian (Cum Laude)'
        WHEN m.ipk >= 3.01 THEN 'Sangat Memuaskan'
        WHEN m.ipk >= 2.76 THEN 'Memuaskan'
        ELSE 'Perlu Pembinaan Akademik'
    END AS predikat_akademik,
    CASE
        WHEN m.ipk >= 3.25 AND m.status_akademik = 'Aktif' AND m.total_sks >= 80 THEN 'Eligible Beasiswa Prestasi'
        ELSE 'Reguler'
    END AS status_beasiswa
FROM SALAM.mahasiswas m;

-- ============================================================================
-- BAGIAN 3: SEED DATA VALID & TRANSAKSI ACID (SAVEPOINT)
-- ============================================================================

INSERT INTO SALAM.mahasiswas (nim, nik, nama_lengkap, email, angkatan, semester, total_sks, ipk, status_akademik)
VALUES
    ('1247050145', '3216082603060006', 'Rio Alfian', 'rlfiann26@gmail.com', 2024, 5, 92, 3.62, 'Aktif'),
    ('1247050101', '3273011504050001', 'Ahmad Fauzan Ramadhan', 'ahmad.fauzan@student.uinsgd.ac.id', 2024, 5, 90, 3.45, 'Aktif'),
    ('1247050118', '3204055208050002', 'Siti Nabila Azzahra', 'nabila.azzahra@student.uinsgd.ac.id', 2024, 5, 94, 3.78, 'Aktif'),
    ('1247050132', '3217021911050003', 'Bagas Pratama Putra', 'bagas.pratama@student.uinsgd.ac.id', 2024, 5, 84, 3.12, 'Cuti')
ON CONFLICT (nim) DO NOTHING;

-- ============================================================================
-- BAGIAN 4 (SOAL 3): SKENARIO PEMBUKTIAN CONSTRAINT BEKERJA
-- (Jalankan satu per satu di Query Tool pgAdmin4 / DBeaver untuk mengambil screenshot error)
-- ============================================================================

/*
-- [UJI 1 - PELANGGARAN PRIMARY KEY (nim duplikat '1247050145')]
-- Ekspektasi: ERROR: duplicate key value violates unique constraint "pk_mahasiswas_nim"
INSERT INTO SALAM.mahasiswas (nim, nik, nama_lengkap, email, angkatan, semester, total_sks, ipk, status_akademik)
VALUES ('1247050145', '3273019999990009', 'Duplikat NIM Rio', 'duplikat.nim@uinsgd.ac.id', 2024, 5, 80, 3.20, 'Aktif');

-- [UJI 2 - PELANGGARAN UNIQUE CONSTRAINT (email duplikat 'rlfiann26@gmail.com')]
-- Ekspektasi: ERROR: duplicate key value violates unique constraint "uq_mahasiswas_email"
INSERT INTO SALAM.mahasiswas (nim, nik, nama_lengkap, email, angkatan, semester, total_sks, ipk, status_akademik)
VALUES ('1247050199', '3273018888880008', 'Mahasiswa Email Sama', 'rlfiann26@gmail.com', 2024, 5, 85, 3.40, 'Aktif');

-- [UJI 3 - PELANGGARAN CHECK CONSTRAINT IPK (ipk = 4.50 > 4.00)]
-- Ekspektasi: ERROR: new row for relation "mahasiswas" violates check constraint "chk_mahasiswas_ipk_range"
INSERT INTO SALAM.mahasiswas (nim, nik, nama_lengkap, email, angkatan, semester, total_sks, ipk, status_akademik)
VALUES ('1247050188', '3273017777770007', 'Mahasiswa IPK Invalid', 'ipk.invalid@uinsgd.ac.id', 2024, 5, 85, 4.50, 'Aktif');

-- [UJI 4 - PELANGGARAN CHECK CONSTRAINT SEMESTER (semester = 16 > 14)]
-- Ekspektasi: ERROR: new row for relation "mahasiswas" violates check constraint "chk_mahasiswas_semester"
INSERT INTO SALAM.mahasiswas (nim, nik, nama_lengkap, email, angkatan, semester, total_sks, ipk, status_akademik)
VALUES ('1247050177', '3273016666660006', 'Mahasiswa Semester Invalid', 'smt.invalid@uinsgd.ac.id', 2024, 16, 85, 3.25, 'Aktif');
*/

-- ============================================================================
-- BAGIAN 5 (SOAL 4): PEMBUATAN USER & MANAJEMEN ROLE (RBAC)
-- ============================================================================

DO $$
BEGIN
    IF NOT EXISTS (SELECT FROM pg_catalog.pg_roles WHERE rolname = 'backend_dev') THEN
        CREATE USER backend_dev WITH PASSWORD 'backend_pass_145';
    END IF;
    IF NOT EXISTS (SELECT FROM pg_catalog.pg_roles WHERE rolname = 'bi_dev') THEN
        CREATE USER bi_dev WITH PASSWORD 'bi_pass_145';
    END IF;
    IF NOT EXISTS (SELECT FROM pg_catalog.pg_roles WHERE rolname = 'data_engineer') THEN
        CREATE USER data_engineer WITH PASSWORD 'de_pass_145';
    END IF;
END
$$;

-- A. Konfigurasi Hak Akses User 1: backend_dev (CRUD semua table di skema SALAM)
GRANT USAGE ON SCHEMA SALAM TO backend_dev;
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA SALAM TO backend_dev;
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA SALAM TO backend_dev;
ALTER DEFAULT PRIVILEGES IN SCHEMA SALAM
    GRANT SELECT, INSERT, UPDATE, DELETE ON TABLES TO backend_dev;
ALTER DEFAULT PRIVILEGES IN SCHEMA SALAM
    GRANT USAGE, SELECT ON SEQUENCES TO backend_dev;

-- Pastikan view analitik tidak bisa dimodifikasi, tetapi table bisa di-CRUD oleh backend_dev

-- B. Konfigurasi Hak Akses User 2: bi_dev (Hanya READ/SELECT semua table & view)
REVOKE ALL PRIVILEGES ON ALL TABLES IN SCHEMA SALAM FROM bi_dev;
REVOKE CREATE ON SCHEMA SALAM FROM bi_dev;
GRANT USAGE ON SCHEMA SALAM TO bi_dev;
GRANT SELECT ON ALL TABLES IN SCHEMA SALAM TO bi_dev;
ALTER DEFAULT PRIVILEGES IN SCHEMA SALAM
    GRANT SELECT ON TABLES TO bi_dev;

-- C. Konfigurasi Hak Akses User 3: data_engineer (CREATE, MODIFY/ALTER, DROP semua objects & CRUD semua table)
GRANT USAGE, CREATE ON SCHEMA SALAM TO data_engineer;
GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA SALAM TO data_engineer;
GRANT ALL PRIVILEGES ON ALL SEQUENCES IN SCHEMA SALAM TO data_engineer;
GRANT ALL PRIVILEGES ON ALL FUNCTIONS IN SCHEMA SALAM TO data_engineer;

-- Catatan Penting PostgreSQL: Agar data_engineer dapat melakukan MODIFY (ALTER) dan DROP
-- pada objek yang sudah ada di skema SALAM, kepemilikan (ownership) objek & skema
-- diberikan kepada data_engineer (serta default privileges diatur untuk tabel baru).
ALTER SCHEMA SALAM OWNER TO data_engineer;
ALTER TABLE SALAM.mahasiswas OWNER TO data_engineer;
ALTER TABLE SALAM.log_audit_akademik OWNER TO data_engineer;
ALTER VIEW SALAM.vw_monitoring_akademik OWNER TO data_engineer;
ALTER FUNCTION SALAM.fn_catat_perubahan_akademik() OWNER TO data_engineer;

ALTER DEFAULT PRIVILEGES FOR ROLE data_engineer IN SCHEMA SALAM
    GRANT SELECT, INSERT, UPDATE, DELETE ON TABLES TO backend_dev;
ALTER DEFAULT PRIVILEGES FOR ROLE data_engineer IN SCHEMA SALAM
    GRANT USAGE, SELECT ON SEQUENCES TO backend_dev;
ALTER DEFAULT PRIVILEGES FOR ROLE data_engineer IN SCHEMA SALAM
    GRANT SELECT ON TABLES TO bi_dev;

-- ============================================================================
-- BAGIAN 6 (SOAL 4): SKENARIO PEMBUKTIAN HAK AKSES ROLE BEKERJA
-- ============================================================================

/*
-- ----------------------------------------------------------------------------
-- SKENARIO A: PENGUJIAN USER backend_dev (Bisa CRUD Tabel, Gagal CREATE/DROP Tabel)
-- ----------------------------------------------------------------------------
SET ROLE backend_dev;
SELECT current_user, session_user;

-- 1. CREATE (INSERT) & READ (SELECT) -> BERHASIL
INSERT INTO SALAM.mahasiswas (nim, nik, nama_lengkap, email, angkatan, semester, total_sks, ipk, status_akademik)
VALUES ('1247050150', '3273011205050009', 'Rizky Ramadhan', 'rizky.ramadhan@student.uinsgd.ac.id', 2024, 5, 88, 3.40, 'Aktif');

-- 2. UPDATE (Memicu Trigger Audit Otomatis) -> BERHASIL
UPDATE SALAM.mahasiswas SET ipk = 3.75 WHERE nim = '1247050145';
SELECT * FROM SALAM.log_audit_akademik;

-- 3. DELETE -> BERHASIL
DELETE FROM SALAM.mahasiswas WHERE nim = '1247050150';

-- 4. Percobaan DDL (CREATE TABLE / DROP TABLE) -> DITOLAK (ERROR: permission denied for schema salam)
CREATE TABLE SALAM.uji_backend (id INT);
DROP TABLE SALAM.mahasiswas;

RESET ROLE;

-- ----------------------------------------------------------------------------
-- SKENARIO B: PENGUJIAN USER bi_dev (Hanya Bisa SELECT Tabel/View, Gagal INSERT/UPDATE/DELETE/DDL)
-- ----------------------------------------------------------------------------
SET ROLE bi_dev;
SELECT current_user, session_user;

-- 1. READ/SELECT Tabel & View -> BERHASIL
SELECT * FROM SALAM.mahasiswas;
SELECT * FROM SALAM.vw_monitoring_akademik;

-- 2. Percobaan INSERT -> DITOLAK (ERROR: permission denied for table mahasiswas)
INSERT INTO SALAM.mahasiswas (nim, nik, nama_lengkap, email, angkatan, semester, total_sks, ipk, status_akademik)
VALUES ('1247050160', '3273011506050010', 'percobaan_bi', 'bi@uinsgd.ac.id', 2024, 5, 80, 3.10, 'Aktif');

-- 3. Percobaan UPDATE / DELETE -> DITOLAK (ERROR: permission denied for table mahasiswas)
UPDATE SALAM.mahasiswas SET ipk = 4.00 WHERE nim = '1247050145';
DELETE FROM SALAM.mahasiswas WHERE nim = '1247050145';

RESET ROLE;

-- ----------------------------------------------------------------------------
-- SKENARIO C: PENGUJIAN USER data_engineer (Bisa CREATE, MODIFY/ALTER, DROP Objects & CRUD Tabel)
-- ----------------------------------------------------------------------------
SET ROLE data_engineer;
SELECT current_user, session_user;

-- 1. CREATE OBJECT (Membuat tabel baru di skema SALAM) -> BERHASIL
CREATE TABLE SALAM.publikasi_mahasiswa (
    pub_id SERIAL PRIMARY KEY,
    nim CHAR(10) NOT NULL REFERENCES SALAM.mahasiswas(nim),
    judul_karya VARCHAR(200) NOT NULL,
    tahun_terbit INT NOT NULL CHECK (tahun_terbit >= 2020)
);

-- 2. MODIFY OBJECT (ALTER TABLE menambahkan kolom) -> BERHASIL
ALTER TABLE SALAM.publikasi_mahasiswa ADD COLUMN indeks_jurnal VARCHAR(30) DEFAULT 'SINTA 3';

-- 3. CRUD pada Tabel -> BERHASIL
INSERT INTO SALAM.publikasi_mahasiswa (nim, judul_karya, tahun_terbit, indeks_jurnal)
VALUES ('1247050145', 'Optimasi Containerized PostgreSQL pada Sistem Informasi Akademik', 2026, 'SINTA 2');
SELECT * FROM SALAM.publikasi_mahasiswa;

-- 4. DROP OBJECT -> BERHASIL
DROP TABLE SALAM.publikasi_mahasiswa;

RESET ROLE;
*/