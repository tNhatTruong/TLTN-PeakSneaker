# PeakSneaker - E-Commerce Sneaker Platform

Đồ án Tiểu luận Tốt nghiệp Đại học: Hệ thống thương mại điện tử chuyên kinh doanh giày Sneaker chính hãng, tích hợp quản lý kho lô date (FEFO/FIFO), cổng thanh toán VNPay, đơn vị vận chuyển Giao Hàng Nhanh (GHN), và kiến trúc bảo mật đa tầng.

---

## 🏗️ Kiến trúc Công nghệ (Tech Stack)

- **Backend:** Spring Boot 3.4.x, Java 21 LTS (Virtual Threads - Project Loom), Spring Data JPA (Hibernate 7), Spring Security 6, JJWT 0.12.x, Gradle (Kotlin DSL).
- **Frontend:** React 19, TypeScript, Vite 8, Tailwind CSS, pnpm v12.
- **Database & Hạ tầng:** PostgreSQL 16 Alpine (chạy container hóa qua Docker Compose trên port `5433`), DDL 24 bảng quan hệ, Full-text Search (pg_trgm + unaccent).
- **Mô hình Monorepo:** Clean Polyglot Monorepo (`backend/` độc lập với `frontend/`), điều phối qua Native Runner script.

---

## 🚀 Khởi chạy Dự án (Chỉ 1 câu lệnh)

Để khởi động toàn bộ hệ thống gồm **Docker Database**, **Backend (Spring Boot :8080)** và **Frontend (React Vite :5173)** đồng thời với log song song:

### Cách 1: PowerShell (Khuyên dùng)
```powershell
.\dev.ps1
```

### Cách 2: Command Prompt (CMD) hoặc gõ nhanh
```cmd
.\dev
```

### Các tùy chọn nâng cao:
- **Chỉ chạy Database:** `.\dev.ps1 -DbOnly`
- **Chỉ chạy Backend:** `.\dev.ps1 -BackendOnly`
- **Chỉ chạy Frontend:** `.\dev.ps1 -FrontendOnly`

> Nhấn `Ctrl + C` để tắt đồng thời cả Backend và Frontend an toàn.

---

## 📂 Cấu trúc Thư mục

```text
TL-PeakSneaker/
├── .agents/                 # AI Pair Programming Context & System Rules (Git ignored)
├── backend/                 # Mã nguồn Server (Spring Boot 3.4 & Java 21)
├── frontend/                # Giao diện Khách hàng & Quản trị (React 19 & Vite 8)
├── infra/                   # Hạ tầng Docker Compose & CSDL PostgreSQL 16 (DDL Schema)
├── docs/                    # Tài liệu đặc tả, hồ sơ đề cương & báo cáo tiểu luận
├── dev.ps1                  # Single-command Fullstack Runner cho PowerShell
├── dev.cmd                  # Wrapper runner cho CMD/Terminal
├── .env.example             # Biến môi trường mẫu chuẩn 12-Factor
└── README.md                # Tài liệu hướng dẫn dự án
```
