# PeakSneaker - E-Commerce Sneaker Platform

Đồ án Tiểu luận Tốt nghiệp Đại học: Hệ thống thương mại điện tử chuyên kinh doanh giày Sneaker chính hãng, tích hợp quản lý kho lô date (FEFO/FIFO), cổng thanh toán VNPay, đơn vị vận chuyển Giao Hàng Nhanh (GHN), và kiến trúc bảo mật đa tầng.

---

## 🏗️ Kiến trúc Công nghệ (Tech Stack)

- **Backend:** Spring Boot 3.4.x, Java 21 LTS (Virtual Threads - Project Loom), Spring Data JPA (Hibernate 7), Spring Security 6, JJWT 0.12.x, Gradle (Kotlin DSL).
- **Frontend:** React 19, TypeScript, Vite 8, Tailwind CSS, pnpm v12.
- **Database & Hạ tầng:** PostgreSQL 16 Alpine (chạy container hóa qua Docker Compose trên port `5433`), DDL 24 bảng quan hệ, Full-text Search (pg_trgm + unaccent).
- **Mô hình Monorepo:** Clean Polyglot Monorepo (`backend/` độc lập với `frontend/`), điều phối qua `pnpm dev` siêu nhẹ (không sinh `node_modules` ở root).

---

## 🚀 Khởi chạy Dự án (Chỉ 1 câu lệnh duy nhất)

Để khởi động toàn bộ hệ thống gồm **Docker Database (PostgreSQL :5433)**, **Backend (Spring Boot :8080)** và **Frontend (React Vite :5173)** đồng thời với log song song:

```bash
pnpm dev
```

> **Cách thức hoạt động:**
> 1. Tự động kiểm tra và khởi chạy PostgreSQL container trên Docker nếu chưa bật.
> 2. Sử dụng `pnpm dlx concurrently` để chạy đồng thời cả Backend và Frontend với log phân màu trực quan (`[BACKEND]`, `[FRONTEND]`).
> 3. Hoàn toàn **không cần cài đặt `node_modules` ở thư mục gốc**, giữ dự án luôn sạch sẽ.
> 4. Nhấn `Ctrl + C` để tắt đồng thời cả Backend và Frontend an toàn.

### Các lệnh hỗ trợ khác:
- **Chỉ bật Database:** `pnpm run db:up`
- **Tắt Database:** `pnpm run db:down`
- **Chỉ chạy Backend:** `pnpm run dev:backend`
- **Chỉ chạy Frontend:** `pnpm run dev:frontend`
- **Build Backend:** `pnpm run build:backend`
- **Build Frontend:** `pnpm run build:frontend`

---

## 📂 Cấu trúc Thư mục

```text
TL-PeakSneaker/
├── .agents/                 # AI Pair Programming Context & System Rules (Git ignored)
├── backend/                 # Mã nguồn Server (Spring Boot 3.4 & Java 21)
├── frontend/                # Giao diện Khách hàng & Quản trị (React 19 & Vite 8)
├── infra/                   # Hạ tầng Docker Compose & CSDL PostgreSQL 16 (DDL Schema)
├── docs/                    # Tài liệu đặc tả, hồ sơ đề cương & báo cáo tiểu luận
├── .env.example             # Biến môi trường mẫu chuẩn 12-Factor
├── package.json             # Root Orchestrator (Zero-dependency, điều phối pnpm dev)
└── README.md                # Tài liệu hướng dẫn dự án
```
