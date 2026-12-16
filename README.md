# PeakSneaker — Website Thương mại Điện tử Bán Giày Sneaker

> **Đề tài Tiểu luận Tốt nghiệp Đại học — Khoa Công nghệ Thông tin, Trường Đại học Nông Lâm TP.HCM**  
> **Sinh viên thực hiện:** Trần Nhật Trường (MSSV: 22130306 — Lớp: DH22DTA)  
> **Giảng viên hướng dẫn:** ThS. Khương Hải Châu

## 1. Giới thiệu

**PeakSneaker** là hệ thống web thương mại điện tử bán giày thể thao (sneaker) xây dựng theo kiến trúc **Client–Server (RESTful API)**, tách biệt rõ giao diện người dùng (SPA) và dịch vụ nghiệp vụ phía máy chủ. Hệ thống đáp ứng đầy đủ nhu cầu mua sắm trực tuyến của **Khách hàng** cùng quy trình vận hành – quản trị bán hàng, kho vận và hậu mãi cho **Nhân viên** và **Quản trị viên**.

### Tính năng nổi bật
- **Phân hệ Khách hàng (Storefront):** Tìm kiếm/lọc đa tiêu chí, **gợi ý sản phẩm tương đồng theo thuật toán Content-Based Cosine Similarity**, đăng ký xác thực OTP qua email, đăng nhập Email & Google OAuth 2.0, quản lý sổ địa chỉ 3 cấp Giao Hàng Nhanh, giỏ hàng đổi trực tiếp biến thể, đặt hàng **COD / VNPay Sandbox** (có khóa tồn kho đồng thời & chống trùng đơn), xác nhận nhận hàng hai chiều, gửi yêu cầu đổi trả kèm ảnh minh chứng và đánh giá sản phẩm.
- **Phân hệ Quản trị & Vận hành (Admin Portal):** Quản lý danh mục phân cấp, thương hiệu, dòng giày, sản phẩm đa biến thể gắn ảnh Cloudinary, xử lý đơn hàng một chiều, tạo & in vận đơn GHN khổ A5, duyệt & kiểm định đổi trả tách bạch số lượng thực nhận và tái nhập kho, **quản lý tồn kho theo biến thể & lô hàng (nhập lô, phong tỏa lô lỗi, truy xuất đơn ảnh hưởng lập khiếu nại)**, **dự báo tồn kho 5 mức cảnh báo**, quản lý mã giảm giá, **phân quyền RBAC đồng bộ 13 trang quản trị**, nhật ký hoạt động hệ thống và bảng thống kê doanh thu.

## 2. Công nghệ sử dụng

| Thành phần | Công nghệ chính |
| :--- | :--- |
| **Back-end** | Java 21 LTS, Spring Boot 3.5, Spring Data JPA, Hibernate ORM, Spring Security 6, JWT (HS256), BCrypt, Gradle Wrapper |
| **Front-end** | TypeScript 6, React 19, Vite 8, Tailwind CSS 4, React Router 7, Axios, Recharts, pnpm |
| **Cơ sở dữ liệu** | PostgreSQL 16 (Docker Compose) |
| **Dịch vụ tích hợp** | VNPay Sandbox (Return URL & IPN), Giao Hàng Nhanh (GHN API / Simulator), Cloudinary, Google OAuth 2.0, SMTP Gmail |

## 3. Cấu trúc thư mục

```text
TLTN-PeakSneaker/
├── backend/          # Mã nguồn Spring Boot 3.5 (Java 21 LTS, Gradle)
├── frontend/         # Mã nguồn React 19 + TypeScript 6 + Vite 8 + Tailwind CSS 4
├── infra/            # Docker Compose PostgreSQL 16 & script khởi tạo peaksneaker.sql
├── package.json      # Script khởi chạy đồng thời DB + Backend + Frontend qua pnpm
└── README.md
```

## 4. Yêu cầu môi trường

- **Java Development Kit (JDK):** `21 LTS`
- **Node.js:** `20+ LTS` và **pnpm:** `12+` (`corepack enable` hoặc `npm install -g pnpm`)
- **Docker Desktop** (hỗ trợ `docker compose`)

## 5. Hướng dẫn cấu hình & khởi chạy

### Bước 1: Cài đặt thư viện Frontend & Root Runner
```bash
pnpm install
```

### Bước 2: Khởi tạo các tệp cấu hình môi trường
1. **Backend (`backend/src/main/resources/`):** Sao chép 5 tệp mẫu `*.properties.example` thành tệp `.properties` tương ứng và điền khóa sandbox/dịch vụ của bạn:
   - `application-vnpay.properties` *(từ `application-vnpay.properties.example`)*
   - `application-ghn.properties` *(từ `application-ghn.properties.example`)*
   - `application-cloudinary.properties` *(từ `application-cloudinary.properties.example`)*
   - `application-mail.properties` *(từ `application-mail.properties.example`)*
   - `application-google.properties` *(từ `application-google.properties.example`)*
   *(Các tệp lõi `application.properties`, `application-postgres.properties`, `application-security.properties` đã được cấu hình sẵn cho môi trường phát triển cục bộ.)*

2. **Frontend (`frontend/`):** Sao chép `frontend/.env.example` thành `frontend/.env` và cập nhật:
   ```env
   VITE_API_URL=http://localhost:8080/api/v1
   VITE_GOOGLE_CLIENT_ID=<YOUR_GOOGLE_CLIENT_ID>
   ```

### Bước 3: Khởi động cơ sở dữ liệu PostgreSQL 16 (Docker)
```bash
docker compose -f infra/docker-compose.yml up -d
```
CSDL lắng nghe mặc định tại `localhost:5434` (`database: peaksneaker_db`, tự động nạp dữ liệu từ `infra/peaksneaker.sql`).

### Bước 4: Khởi chạy hệ thống
- **Cách 1 — Chạy gộp đồng thời (DB + Backend + Frontend):**
  ```bash
  pnpm dev
  ```
- **Cách 2 — Chạy tách 2 cửa sổ terminal:**
  ```bash
  # Terminal 1 (Backend - http://localhost:8080)
  cd backend
  .\gradlew.bat bootRun

  # Terminal 2 (Frontend - http://localhost:5173)
  cd frontend
  pnpm dev
  ```

### Bước 5: Kiểm thử & đóng gói sản phẩm
```bash
# Kiểm thử tự động Backend (JUnit 5 + Spring Boot Test)
cd backend && .\gradlew.bat test

# Biên dịch & kiểm tra kiểu Frontend (TypeScript + Vite Production Build)
cd frontend && pnpm build
```
