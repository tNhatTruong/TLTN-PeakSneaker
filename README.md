# PeakSneaker — Website Thương mại Điện tử Bán Giày Sneaker

> **Đề tài Tiểu luận Tốt nghiệp Đại học:** *Xây dựng Website bán giày Sneaker sử dụng React JS và Spring Boot*  
> **Đơn vị:** Khoa Công nghệ Thông tin — Trường Đại học Nông Lâm TP.HCM  
> **Sinh viên thực hiện:** Trần Nhật Trường (MSSV: `22130306` — Lớp: `DH22DTA`)  
> **Giảng viên hướng dẫn:** ThS. Khương Hải Châu

---

## 1. Tổng quan dự án

**PeakSneaker** là hệ thống thương mại điện tử bán giày thể thao (sneaker) dành cho cửa hàng quy mô vừa và nhỏ, được xây dựng theo kiến trúc **Client–Server (Single-Page Application + RESTful API)**. Hệ thống kết nối khép kín luồng mua sắm trực tuyến, thanh toán, giao vận với nghiệp vụ quản trị bán hàng, tồn kho theo lô, đổi trả hai chiều và phân quyền truy cập theo trang.

### Các điểm nhấn kỹ thuật
- **Kiểm soát tồn kho đồng thời & chống trùng đơn:** Sử dụng khóa bi quan mức dòng (`Pessimistic Locking — SELECT ... FOR UPDATE`) trên bảng `product_variants` kết hợp khóa định danh lượt đặt hàng (`checkout_key`) để ngăn sai lệch tồn kho và chống tạo trùng đơn hàng khi phát sinh nhiều yêu cầu đồng thời.
- **Quản trị chuỗi cung ứng theo lô (Batch Traceability & Quarantine):** Nhập kho theo từng lô (`inventory_batches`), tự động khấu trừ/hoàn kho theo lô, cho phép phong tỏa/giải phóng lô hàng lỗi đồng bộ tồn kho biến thể, truy xuất ngược danh sách đơn hàng bị ảnh hưởng và lập biên bản khiếu nại nhà cung cấp (in A4).
- **Dự báo & cảnh báo tồn kho 5 mức:** Tự động tính tốc độ tiêu thụ và số ngày còn hàng để phân loại 5 trạng thái (*Hết hàng*, *Nguy cấp*, *Sắp hết*, *Bán chậm*, *Ổn định*), hỗ trợ cập nhật trực tiếp định mức cảnh báo an toàn (`safetyStockThreshold`).
- **Xác nhận giao hàng & đổi trả hai chiều:** Tích hợp đối soát VNPay Sandbox (`HMAC-SHA512`, Return URL & IPN), Webhook Giao Hàng Nhanh (GHN) tiến một chiều có kiểm soát idempotency, xác nhận đã nhận hàng từ phía Khách hàng kèm tác vụ tự hoàn thành sau 7 ngày (`OrderCleanupScheduler`), và quy trình đổi trả tách bạch số lượng thực nhận với số lượng tái nhập kho.
- **Gợi ý sản phẩm tương đồng (Content-Based Cosine Similarity):** Mã hóa đặc trưng sản phẩm theo 7 nhóm thuộc tính có trọng số (*thương hiệu, dòng giày, danh mục, giới tính, phân loại, màu sắc, khoảng giá*) và tính hệ số tương đồng Cosine để đề xuất tối đa 10 sản phẩm tương đồng ngay cả khi thiếu lịch sử mua sắm (*cold-start*).
- **Phân quyền RBAC đồng bộ 13 trang quản trị & Nhật ký hệ thống:** Kiểm soát quyền truy cập ở cả Backend (`@PreAuthorize` + `UserPermission`) lẫn giao diện Admin Portal (`13` trang), ghi vết tự động thao tác quản trị qua `AdminAuditFilter`.
- **Truy vết mã nguồn – thiết kế:** Toàn bộ các luồng nghiệp vụ chính trên Backend và Frontend được gắn chú thích truy vết chuẩn `// SD-XX.Y.` khớp 1–1 với 21 sơ đồ tuần tự trong tài liệu thiết kế.

---

## 2. Phân hệ chức năng chính

| Nhóm tác nhân | Chức năng cốt lõi |
| :--- | :--- |
| **Khách hàng** *(Storefront)* | Tìm kiếm và lọc sản phẩm đa tiêu chí (thương hiệu, dòng giày, danh mục, kích cỡ, màu sắc, khoảng giá); xem chi tiết biến thể và sản phẩm gợi ý Cosine; đăng ký xác thực OTP qua email, đăng nhập Email hoặc Google OAuth 2.0; quản lý hồ sơ, sổ địa chỉ 3 cấp GHN, danh sách yêu thích, kho mã giảm giá và liên hệ hỗ trợ; giỏ hàng hỗ trợ đổi trực tiếp số lượng & biến thể; đặt hàng COD / VNPay Sandbox; theo dõi hành trình đơn, xác nhận đã nhận hàng, gửi yêu cầu đổi trả kèm ảnh minh chứng và đánh giá sản phẩm sau khi hoàn thành đơn. |
| **Nhân viên** *(Admin Portal)* | Quản lý danh mục phân cấp cha–con, thương hiệu, dòng giày, sản phẩm đa biến thể gắn ảnh Cloudinary và chương trình mã giảm giá; xử lý đơn hàng một chiều, tạo đơn trực tiếp, tạo và in vận đơn GHN khổ A5; duyệt, kiểm định vật lý và hoàn tất đổi trả hàng; quản lý tồn kho biến thể, nhập kho theo lô, phong tỏa lô lỗi, truy xuất đơn ảnh hưởng và xem dự báo tồn kho 5 mức cảnh báo. |
| **Quản trị viên** *(Super Admin)* | Kế thừa toàn bộ quyền của Nhân viên; quản lý hồ sơ khách hàng theo phân hạng CRM, kiểm duyệt/phản hồi đánh giá và trả lời liên hệ qua email; quản lý tài khoản nhân sự và ma trận phân quyền RBAC đồng bộ 13 trang quản trị; tra cứu nhật ký hoạt động quản trị – biến động tồn kho và xem bảng thống kê doanh thu/KPI kèm xuất CSV UTF-8 BOM. |

---

## 3. Ngăn xếp công nghệ (Tech Stack)

| Tầng hệ thống | Công nghệ & Phiên bản |
| :--- | :--- |
| **Back-end** | Java `21 LTS`, Spring Boot `3.5`, Spring Data JPA, Hibernate ORM, Spring Security `6`, JWT (`HS256`), BCrypt, Gradle Wrapper |
| **Front-end** | TypeScript `6`, React `19`, Vite `8`, Tailwind CSS `4`, React Router `7`, Axios, Recharts, `pnpm 12` |
| **Cơ sở dữ liệu** | PostgreSQL `16` (`33` bảng chuẩn hóa 3NF, `43` khóa ngoại — đóng gói bằng Docker Compose) |
| **Dịch vụ tích hợp** | VNPay Sandbox (Return URL & IPN), Giao Hàng Nhanh (GHN API & Local Webhook Simulator), Cloudinary (CDN), Google OAuth `2.0`, SMTP Gmail |

---

## 4. Cấu trúc mã nguồn

```text
TLTN-PeakSneaker/
├── backend/                               # Dịch vụ Back-end Spring Boot 3.5 (Java 21 LTS)
│   ├── src/main/java/com/peaksneaker/
│   │   ├── config/                        # Cấu hình Cloudinary, VNPay
│   │   ├── controller/                    # 27 nhóm RESTful API Controller (Storefront, Admin, Webhook)
│   │   ├── dto/                           # Request / Response DTO & ApiResponse<T>
│   │   ├── entity/                        # 31 lớp thực thể JPA ánh xạ PostgreSQL 16
│   │   ├── enums/                         # 20 kiểu liệt kê trạng thái và phân loại nghiệp vụ
│   │   ├── exception/                     # Xử lý ngoại lệ tập trung GlobalExceptionHandler
│   │   ├── repository/                    # 37 Spring Data JPA Repository & Specification
│   │   ├── scheduler/                     # OrderCleanupScheduler (hủy đơn VNPay 15p & chốt đơn 7 ngày)
│   │   ├── security/                      # Spring Security 6, JwtAuthFilter, RateLimitingFilter, AdminAuditFilter
│   │   └── service/                       # Service interface, ServiceImpl, Cosine, Cloudinary, VNPay, GHN, SMTP
│   ├── src/main/resources/                # 3 tệp cấu hình lõi + 5 tệp mẫu *.properties.example
│   └── src/test/                          # 25 bộ kiểm thử tự động JUnit 5 & Spring Boot Integration Test
├── frontend/                              # Ứng dụng Front-end React 19 + TypeScript 6 + Vite 8
│   ├── public/                            # Logo, banner, icon thương hiệu và thanh toán
│   ├── src/
│   │   ├── components/                    # Component dùng chung (Storefront & Admin StickyFilter/Modals)
│   │   ├── context/                       # AuthContext, CartContext, ConfirmDialogContext
│   │   ├── hooks/                         # Custom Hooks (useConfirm, useDebounce, useDelayedLoading)
│   │   ├── pages/                         # 22 trang Storefront/Khách hàng & 13 trang Admin Portal
│   │   ├── services/                      # Axios client + 28 lớp gọi REST API
│   │   ├── types/ & utils/                # Kiểu TypeScript & tiện ích định dạng/khoảng ngày
│   └── .env.example                       # Mẫu biến môi trường Front-end
├── infra/
│   ├── docker-compose.yml                 # Container PostgreSQL 16 Alpine (cổng mặc định 5434)
│   └── peaksneaker.sql                    # Script khởi tạo lược đồ CSDL & dữ liệu mẫu
├── simulate-ghn-delivery.ps1              # Công cụ mô phỏng Webhook giao vận GHN (Forward-Only FSM)
├── package.json                           # Script chạy gộp DB + Back-end + Front-end bằng concurrently
└── README.md
```

---

## 5. Yêu cầu môi trường

- **Java Development Kit (JDK):** `21 LTS`
- **Node.js:** `20+ LTS` và **pnpm:** `12+` *(khuyến nghị kích hoạt qua `corepack enable` hoặc `npm install -g pnpm`)*
- **Docker Desktop** *(hỗ trợ `docker compose`)*
- **Git** & trình duyệt web hiện đại (Chrome / Edge)

---

## 6. Hướng dẫn cài đặt và khởi chạy từ đầu

### Bước 1: Clone dự án và cài đặt thư viện
```bash
git clone https://github.com/tNhatTruong/TLTN-PeakSneaker.git
cd TLTN-PeakSneaker
pnpm install
```

### Bước 2: Tạo các tệp cấu hình môi trường *(tùy chọn cho kiểm thử nhanh)*
> Các tệp chứa khóa bí mật được loại khỏi Git qua `.gitignore`.
>
> **Khởi chạy nhanh không cần đăng ký dịch vụ ngoài:** Back-end đã thiết lập sẵn giá trị mặc định an toàn cho các khóa tích hợp ngoài. Bạn có thể **bỏ qua Bước 2** và đi thẳng tới **Bước 3 → Bước 4** để chạy ngay toàn bộ chức năng nội bộ (Storefront, tìm kiếm, gợi ý Cosine, đặt hàng COD, quản trị Admin Portal, quản lý kho theo lô, đổi trả, phân quyền RBAC, nhật ký hệ thống, thống kê). Chỉ cần tạo các tệp `.properties` bên dưới khi muốn kiểm thử luồng VNPay Sandbox, GHN API, tải ảnh Cloudinary, gửi email OTP hoặc đăng nhập Google OAuth.

#### 2.1. Cấu hình Back-end (`backend/src/main/resources/`)
Ba tệp cấu hình lõi đã có sẵn và chạy trực tiếp cho môi trường cục bộ:
- `application.properties` *(nạp các Spring Profile & cấu hình chung, cổng `8080`)*
- `application-postgres.properties` *(kết nối PostgreSQL `localhost:5434/peaksneaker_db`)*
- `application-security.properties` *(khóa ký JWT cục bộ & thời hạn token)*

Sao chép **5 tệp mẫu tích hợp ngoài** sang tệp `.properties` tương ứng (PowerShell):
```powershell
Copy-Item backend\src\main\resources\application-vnpay.properties.example      backend\src\main\resources\application-vnpay.properties
Copy-Item backend\src\main\resources\application-ghn.properties.example        backend\src\main\resources\application-ghn.properties
Copy-Item backend\src\main\resources\application-cloudinary.properties.example backend\src\main\resources\application-cloudinary.properties
Copy-Item backend\src\main\resources\application-mail.properties.example       backend\src\main\resources\application-mail.properties
Copy-Item backend\src\main\resources\application-google.properties.example     backend\src\main\resources\application-google.properties
```
Sau đó điền các khóa `<YOUR_...>` trong 5 tệp vừa tạo:
- `application-vnpay.properties`: `vnp_TmnCode`, `vnp_HashSecret` *(từ VNPay Sandbox)*
- `application-ghn.properties`: `ghn.api.token`, `ghn.api.shopId`, `ghn.webhook.secret` *(chuỗi bí mật tự đặt để xác thực Webhook cục bộ)*
- `application-cloudinary.properties`: `cloudinary.cloud-name`, `cloudinary.api-key`, `cloudinary.api-secret`
- `application-mail.properties`: `spring.mail.username`, `spring.mail.password` *(Gmail App Password)*
- `application-google.properties`: `google.client.id`, `google.client.secret` *(Google Cloud OAuth 2.0)*

#### 2.2. Cấu hình Front-end (`frontend/.env`)
```powershell
Copy-Item frontend\.env.example frontend\.env
```
Cập nhật giá trị trong `frontend/.env`:
```env
VITE_API_URL=http://localhost:8080/api/v1
VITE_GOOGLE_CLIENT_ID=<YOUR_GOOGLE_CLIENT_ID>
```

> **Lưu ý:** Người dùng có thể đổi tên container, tên CSDL hoặc cổng PostgreSQL (`POSTGRES_PORT`) trong `infra/docker-compose.yml` nếu máy bị trùng cổng, miễn bảo đảm khớp giá trị trong `application-postgres.properties`.

### Bước 3: Khởi động CSDL PostgreSQL 16 (Docker)
```bash
docker compose -f infra/docker-compose.yml up -d
```
- Container `peaksneaker_dev_db` lắng nghe mặc định tại `localhost:5434` (`peaksneaker_db`).
- Lần khởi tạo đầu tiên tự động nạp toàn bộ dữ liệu từ `infra/peaksneaker.sql`.

### Bước 4: Khởi chạy ứng dụng
- **Cách 1 — Chạy gộp đồng thời (Docker DB + Back-end + Front-end):**
  ```bash
  pnpm dev
  ```
- **Cách 2 — Chạy tách 2 cửa sổ terminal:**
  ```powershell
  # Terminal 1 — Back-end (http://localhost:8080)
  cd backend
  .\gradlew.bat bootRun

  # Terminal 2 — Front-end (http://localhost:5173)
  cd frontend
  pnpm dev
  ```

### Bước 5: Tài khoản kiểm thử có sẵn (Seed Data)
Cơ sở dữ liệu `infra/peaksneaker.sql` đã nạp sẵn đầy đủ danh mục, sản phẩm, lô hàng, đơn hàng mẫu và các tài khoản đã kích hoạt để kiểm thử trực tiếp (không cần gửi OTP qua SMTP):

| Vai trò | Email đăng nhập | Mật khẩu | Phạm vi truy cập |
| :--- | :--- | :--- | :--- |
| **Quản trị viên cấp cao** (`ROLE_SUPER_ADMIN`) | `admin@peaksneaker.com` | `123456` | Toàn quyền `13/13` trang Admin Portal (`/admin`) |
| **Quản lý nhân sự** (`ROLE_STAFF_MANAGER`) | `linh.n@peaksneaker.com` | `123456` | `4` trang: Tổng quan, Khách hàng, Nhân sự & Phân quyền, Nhật ký Hoạt động |
| **Nhân viên bán hàng** (`ROLE_SALES`) | `duc.p@peaksneaker.com` | `123456` | `6` trang: Tổng quan, Đơn hàng, Đổi trả hàng, Sản phẩm, Khách hàng, Khuyến mãi |
| **Nhân viên kho** (`ROLE_WAREHOUSE`) | `mai.nt@peaksneaker.com` | `123456` | `6` trang: Tổng quan, Dự báo & Cảnh báo, Đổi trả hàng, Sản phẩm, Tồn kho & Biến thể, Lô hàng & Truy xuất |
| **Nhân viên CSKH** (`ROLE_SUPPORT`) | `thao.t@peaksneaker.com` | `123456` | `5` trang: Tổng quan, Đơn hàng, Đổi trả hàng, Sản phẩm, Khách hàng |

> Với luồng **Khách hàng (Storefront)**, có thể đăng ký tài khoản mới trực tiếp trên giao diện (khi đã cấu hình SMTP ở Bước 2) hoặc đăng nhập bằng tài khoản khách hàng mẫu trong CSDL.

### Bước 6: Mô phỏng Webhook giao vận GHN (khi kiểm thử / demo cục bộ)
Sau khi tạo vận đơn GHN trong trang Quản lý đơn hàng (`/admin/orders`), dùng script đi kèm để mô phỏng các mốc giao vận tiến một chiều (không cho phép lùi trạng thái):
```powershell
# Mở menu tương tác theo mã vận đơn GHN
.\simulate-ghn-delivery.ps1 -GhnCode "<MA_VAN_DON_GHN>"

# Hoặc chuyển nhanh tới trạng thái đích
.\simulate-ghn-delivery.ps1 -GhnCode "<MA_VAN_DON_GHN>" -TargetStatus "SHIPPING"
.\simulate-ghn-delivery.ps1 -GhnCode "<MA_VAN_DON_GHN>" -TargetStatus "DELIVERED"
```

---

## 7. Kiểm thử và biên dịch sản phẩm

```powershell
# Chạy toàn bộ bộ kiểm thử tự động Back-end (yêu cầu container PostgreSQL đang chạy)
cd backend
.\gradlew.bat test

# Kiểm tra kiểu TypeScript và đóng gói Front-end Production Build
cd frontend
pnpm build
```
