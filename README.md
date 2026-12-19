# UTS Manajemen Basis Data - Sistem Informasi Akademik (SALAM)

Repository ini berisi implementasi skema basis data, konfigurasi Docker Compose untuk PostgreSQL dan pgAdmin, serta pengaturan User & Role-Based Access Control (RBAC) pada basis data SALAM.

## 👤 Informasi Mahasiswa
- **Nama**: Rio Alfian
- **NIM**: 1247050145
- **Kelas / Semester**: D / V - Teknik Informatika
- **Mata Kuliah**: Manajemen Basis Data
- **Dosen Pengampu**: Wildan Budiawan Z, S.T., M.Kom

---

## 🛠️ Arsitektur & Layanan Docker
Proyek ini menggunakan Docker Compose dengan 2 container utama:
1. **PostgreSQL** (`postgres:15-alpine`)
   - **Container Name**: `postgres_rio_alfian`
   - **Database**: `salam_db`
   - **External Port**: `22145`
   - **Internal Port**: `5432`
2. **pgAdmin 4** (`dpage/pgadmin4:latest`)
   - **Container Name**: `pgadmin_rio_alfian`
   - **External Port**: `44145`
   - **Internal Port**: `80`

Volume dan network terisolasi:
- Named Volume: `volume_postgres_rio_145`, `volume_pgadmin_rio_145`
- Bridge Network: `network_salam_rio_145`

---

## 📂 Struktur Berkas
```text
├── .env.example               # Variabel lingkungan & kredensial container
├── docker-compose.yml         # Konfigurasi orkestrasi container Docker
├── init_salam_dan_roles.sql   # DDL skema SALAM, tabel, trigger audit, role & hak akses
└── README.md                  # Dokumentasi proyek
```

---

## 🚀 Cara Menjalankan

0. **Siapkan konfigurasi**: salin `.env.example` menjadi `.env`, lalu isi kata sandinya.

1. **Jalankan Container dengan Docker Compose**:
   ```bash
   docker compose up -d
   ```

2. **Cek Status Container**:
   ```bash
   docker compose ps
   ```

3. **Akses pgAdmin**:
   - URL: `http://localhost:44145`
   - Email: sesuai `PGADMIN_DEFAULT_EMAIL` di `.env`
   - Password: Sesuai konfigurasi `.env`

4. **Koneksi Database dari pgAdmin / DBeaver / Client**:
   - Host: `localhost` (atau nama container `postgres` jika di dalam network Docker)
   - Port: `22145`
   - Maintenance Database: `salam_db`
   - Username / Password: Sesuai konfigurasi `.env` atau user role yang telah dibuat (`dba_rio`, `akademik_app`, `dosen_wali`, `bi_dev`)
