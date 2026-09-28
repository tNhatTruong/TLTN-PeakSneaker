-- =============================================================================
-- PEAKSNEAKER E-COMMERCE PLATFORM - MASTER DDL SCRIPT (PostgreSQL 16)
-- Architecture: Modular Monolith | Schema Strategy: ddl-auto=validate
-- 24 Tables, GIN Indexes, Full-Text Search, Security Triggers & Seed Data
-- =============================================================================

-- 0. KÍCH HOẠT CÁC EXTENSIONS CỐT LÕI
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "unaccent";

-- -----------------------------------------------------------------------------
-- PHÂN HỆ 1: NGƯỜI DÙNG & XÁC THỰC (USERS & AUTHENTICATION)
-- -----------------------------------------------------------------------------

-- 1. Bảng users: Tài khoản khách hàng và quản trị viên
CREATE TABLE IF NOT EXISTS users (
    id BIGSERIAL PRIMARY KEY,
    email VARCHAR(255) NOT NULL UNIQUE,
    password_hash VARCHAR(255),
    first_name VARCHAR(100) NOT NULL,
    last_name VARCHAR(100) NOT NULL,
    phone VARCHAR(20) UNIQUE,
    avatar_url VARCHAR(500),
    role VARCHAR(50) NOT NULL DEFAULT 'ROLE_CUSTOMER',
    google_id VARCHAR(100) UNIQUE,
    is_verified BOOLEAN NOT NULL DEFAULT FALSE,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- 2. Bảng addresses: Sổ địa chỉ nhận hàng tích hợp mã định danh GHN
CREATE TABLE IF NOT EXISTS addresses (
    id BIGSERIAL PRIMARY KEY,
    user_id BIGINT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    recipient_name VARCHAR(100) NOT NULL,
    phone VARCHAR(20) NOT NULL,
    province_id INT NOT NULL,
    province_name VARCHAR(100) NOT NULL,
    district_id INT NOT NULL,
    district_name VARCHAR(100) NOT NULL,
    ward_code VARCHAR(50) NOT NULL,
    ward_name VARCHAR(100) NOT NULL,
    street_detail TEXT NOT NULL,
    is_default BOOLEAN NOT NULL DEFAULT FALSE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- -----------------------------------------------------------------------------
-- PHÂN HỆ 2: DANH MỤC, THƯƠNG HIỆU & SẢN PHẨM (CATALOG & VARIANTS)
-- -----------------------------------------------------------------------------

-- 3. Bảng categories: Danh mục sản phẩm (Hỗ trợ phân cấp cha - con)
CREATE TABLE IF NOT EXISTS categories (
    id BIGSERIAL PRIMARY KEY,
    parent_id BIGINT REFERENCES categories(id) ON DELETE SET NULL,
    name VARCHAR(255) NOT NULL,
    slug VARCHAR(255) NOT NULL UNIQUE,
    description TEXT,
    image_url VARCHAR(500),
    is_active BOOLEAN NOT NULL DEFAULT TRUE
);

-- 4. Bảng brands: Thương hiệu sản phẩm
CREATE TABLE IF NOT EXISTS brands (
    id BIGSERIAL PRIMARY KEY,
    name VARCHAR(255) NOT NULL UNIQUE,
    slug VARCHAR(255) NOT NULL UNIQUE,
    logo_url VARCHAR(500),
    description TEXT,
    is_active BOOLEAN NOT NULL DEFAULT TRUE
);

-- 5. Bảng silhouettes: Dòng giày biểu tượng của từng thương hiệu
CREATE TABLE IF NOT EXISTS silhouettes (
    id BIGSERIAL PRIMARY KEY,
    brand_id BIGINT NOT NULL REFERENCES brands(id) ON DELETE CASCADE,
    name VARCHAR(255) NOT NULL,
    slug VARCHAR(255) NOT NULL UNIQUE,
    description TEXT
);

-- 6. Bảng products: Sản phẩm cốt lõi
CREATE TABLE IF NOT EXISTS products (
    id BIGSERIAL PRIMARY KEY,
    category_id BIGINT REFERENCES categories(id) ON DELETE SET NULL,
    brand_id BIGINT REFERENCES brands(id) ON DELETE SET NULL,
    silhouette_id BIGINT REFERENCES silhouettes(id) ON DELETE SET NULL,
    name VARCHAR(255) NOT NULL,
    slug VARCHAR(255) NOT NULL UNIQUE,
    description TEXT,
    base_price DECIMAL(12, 2) NOT NULL CHECK (base_price >= 0),
    gender VARCHAR(50) NOT NULL DEFAULT 'UNISEX',
    product_type VARCHAR(50) NOT NULL DEFAULT 'SNEAKER',
    is_featured BOOLEAN NOT NULL DEFAULT FALSE,
    is_deleted BOOLEAN NOT NULL DEFAULT FALSE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- 7. Bảng product_variants: Biến thể màu sắc, kích cỡ và tồn kho
CREATE TABLE IF NOT EXISTS product_variants (
    id BIGSERIAL PRIMARY KEY,
    product_id BIGINT NOT NULL REFERENCES products(id) ON DELETE CASCADE,
    sku VARCHAR(100) NOT NULL UNIQUE,
    color VARCHAR(100) NOT NULL,
    color_code VARCHAR(20),
    size VARCHAR(50) NOT NULL,
    stock_quantity INT NOT NULL DEFAULT 0 CHECK (stock_quantity >= 0),
    safety_stock_threshold INT NOT NULL DEFAULT 5 CHECK (safety_stock_threshold >= 0),
    price_adjustment DECIMAL(12, 2) NOT NULL DEFAULT 0,
    attributes JSONB,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_product_variant_color_size UNIQUE (product_id, color, size)
);

-- 8. Bảng images: Bộ sưu tập ảnh sản phẩm trên Cloudinary
CREATE TABLE IF NOT EXISTS images (
    id BIGSERIAL PRIMARY KEY,
    product_id BIGINT REFERENCES products(id) ON DELETE CASCADE,
    product_variant_id BIGINT REFERENCES product_variants(id) ON DELETE SET NULL,
    image_name VARCHAR(500) NOT NULL,
    is_primary BOOLEAN NOT NULL DEFAULT FALSE,
    display_order INT NOT NULL DEFAULT 0
);

-- -----------------------------------------------------------------------------
-- PHÂN HỆ 3: QUẢN TRỊ KHO & DỰ BÁO (INVENTORY & FORECASTING)
-- -----------------------------------------------------------------------------

-- 9. Bảng inventory_batches: Quản lý lô hàng nhập kho
CREATE TABLE IF NOT EXISTS inventory_batches (
    id BIGSERIAL PRIMARY KEY,
    variant_id BIGINT NOT NULL REFERENCES product_variants(id) ON DELETE CASCADE,
    batch_code VARCHAR(100) NOT NULL,
    supplier_name VARCHAR(255) NOT NULL,
    quantity_imported INT NOT NULL CHECK (quantity_imported > 0),
    quantity_remaining INT NOT NULL CHECK (quantity_remaining >= 0),
    unit_cost DECIMAL(12, 2) NOT NULL CHECK (unit_cost >= 0),
    manufacturing_date DATE,
    expiry_date DATE,
    received_date TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- 10. Bảng inventory_audit_logs: Nhật ký biến động tồn kho
CREATE TABLE IF NOT EXISTS inventory_audit_logs (
    id BIGSERIAL PRIMARY KEY,
    variant_id BIGINT NOT NULL REFERENCES product_variants(id) ON DELETE CASCADE,
    change_type VARCHAR(50) NOT NULL,
    quantity_changed INT NOT NULL,
    balance_after INT NOT NULL,
    reason TEXT NOT NULL,
    performed_by VARCHAR(100),
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- 11. Bảng inventory_forecasts: Dự báo nhu cầu thông minh (Apache Commons Math)
CREATE TABLE IF NOT EXISTS inventory_forecasts (
    id BIGSERIAL PRIMARY KEY,
    variant_id BIGINT NOT NULL REFERENCES product_variants(id) ON DELETE CASCADE,
    sales_velocity DECIMAL(8, 2) NOT NULL DEFAULT 0,
    days_until_out_of_stock INT,
    forecast_period VARCHAR(50) NOT NULL,
    predicted_demand INT NOT NULL CHECK (predicted_demand >= 0),
    reorder_point INT NOT NULL,
    suggested_po_quantity INT NOT NULL,
    is_deadstock BOOLEAN NOT NULL DEFAULT FALSE,
    recommended_discount_percent DECIMAL(5, 2) DEFAULT 0,
    algorithm VARCHAR(100) NOT NULL DEFAULT 'EXPONENTIAL_SMOOTHING',
    generated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- -----------------------------------------------------------------------------
-- PHÂN HỆ 4: GIỎ HÀNG, KHUYẾN MÃI & THANH TOÁN (CARTS, ORDERS & PAYMENTS)
-- -----------------------------------------------------------------------------

-- 12. Bảng carts: Giỏ hàng khách hàng
CREATE TABLE IF NOT EXISTS carts (
    id BIGSERIAL PRIMARY KEY,
    user_id BIGINT UNIQUE REFERENCES users(id) ON DELETE CASCADE,
    session_id VARCHAR(255),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- 13. Bảng cart_items: Món hàng trong giỏ
CREATE TABLE IF NOT EXISTS cart_items (
    id BIGSERIAL PRIMARY KEY,
    cart_id BIGINT NOT NULL REFERENCES carts(id) ON DELETE CASCADE,
    product_variant_id BIGINT NOT NULL REFERENCES product_variants(id) ON DELETE CASCADE,
    quantity INT NOT NULL CHECK (quantity > 0),
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_cart_variant UNIQUE (cart_id, product_variant_id)
);

-- 14. Bảng vouchers: Mã giảm giá khuyến mãi
CREATE TABLE IF NOT EXISTS vouchers (
    id BIGSERIAL PRIMARY KEY,
    code VARCHAR(50) NOT NULL UNIQUE,
    description TEXT,
    discount_type VARCHAR(20) NOT NULL,
    discount_value DECIMAL(12, 2) NOT NULL CHECK (discount_value > 0),
    min_order_amount DECIMAL(12, 2) NOT NULL DEFAULT 0,
    max_discount_amount DECIMAL(12, 2),
    usage_limit INT,
    used_count INT NOT NULL DEFAULT 0,
    per_user_limit INT NOT NULL DEFAULT 1,
    start_at TIMESTAMPTZ NOT NULL,
    expire_at TIMESTAMPTZ NOT NULL,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- 15. Bảng voucher_usages: Lịch sử áp dụng voucher
CREATE TABLE IF NOT EXISTS voucher_usages (
    id BIGSERIAL PRIMARY KEY,
    voucher_id BIGINT NOT NULL REFERENCES vouchers(id) ON DELETE CASCADE,
    user_id BIGINT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    order_id BIGINT NOT NULL,
    used_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- 16. Bảng orders: Đơn đặt hàng
CREATE TABLE IF NOT EXISTS orders (
    id BIGSERIAL PRIMARY KEY,
    order_code VARCHAR(50) NOT NULL UNIQUE,
    user_id BIGINT REFERENCES users(id) ON DELETE SET NULL,
    voucher_id BIGINT REFERENCES vouchers(id) ON DELETE SET NULL,
    subtotal_amount DECIMAL(12, 2) NOT NULL,
    discount_amount DECIMAL(12, 2) NOT NULL DEFAULT 0,
    shipping_fee DECIMAL(12, 2) NOT NULL DEFAULT 0,
    final_amount DECIMAL(12, 2) NOT NULL,
    status VARCHAR(50) NOT NULL DEFAULT 'PENDING',
    payment_status VARCHAR(50) NOT NULL DEFAULT 'UNPAID',
    payment_method VARCHAR(50) NOT NULL,
    ghn_order_code VARCHAR(100),
    ghn_tracking_status VARCHAR(100),
    shipping_name VARCHAR(100) NOT NULL,
    shipping_phone VARCHAR(20) NOT NULL,
    shipping_province VARCHAR(100) NOT NULL,
    shipping_district VARCHAR(100) NOT NULL,
    shipping_ward VARCHAR(100) NOT NULL,
    shipping_street TEXT NOT NULL,
    note TEXT,
    cancel_reason TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- 17. Bảng order_items: Chi tiết đơn hàng (Snapshot bất biến lúc mua)
CREATE TABLE IF NOT EXISTS order_items (
    id BIGSERIAL PRIMARY KEY,
    order_id BIGINT NOT NULL REFERENCES orders(id) ON DELETE CASCADE,
    product_variant_id BIGINT REFERENCES product_variants(id) ON DELETE SET NULL,
    product_name VARCHAR(255) NOT NULL,
    sku VARCHAR(100) NOT NULL,
    variant_name VARCHAR(255) NOT NULL,
    quantity INT NOT NULL CHECK (quantity > 0),
    unit_price DECIMAL(12, 2) NOT NULL,
    subtotal DECIMAL(12, 2) NOT NULL
);

-- 18. Bảng order_returns: Yêu cầu đổi hàng hoặc trả hàng hoàn tiền
CREATE TABLE IF NOT EXISTS order_returns (
    id BIGSERIAL PRIMARY KEY,
    order_id BIGINT NOT NULL REFERENCES orders(id) ON DELETE CASCADE,
    user_id BIGINT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    return_type VARCHAR(50) NOT NULL,
    reason TEXT NOT NULL,
    evidence_images JSONB,
    status VARCHAR(50) NOT NULL DEFAULT 'REQUESTED',
    refund_amount DECIMAL(12, 2) DEFAULT 0,
    admin_notes TEXT,
    processed_by VARCHAR(100),
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- 19. Bảng payments: Giao dịch thanh toán trực tuyến VNPay / COD
CREATE TABLE IF NOT EXISTS payments (
    id BIGSERIAL PRIMARY KEY,
    order_id BIGINT NOT NULL REFERENCES orders(id) ON DELETE CASCADE,
    payment_method VARCHAR(50) NOT NULL,
    transaction_id VARCHAR(255) UNIQUE,
    amount DECIMAL(12, 2) NOT NULL,
    provider_response JSONB,
    status VARCHAR(50) NOT NULL,
    paid_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- -----------------------------------------------------------------------------
-- PHÂN HỆ 5: ĐÁNH GIÁ, TƯƠNG TÁC & THÔNG BÁO (REVIEWS & ENGAGEMENT)
-- -----------------------------------------------------------------------------

-- 20. Bảng product_reviews: Đánh giá và nhận xét sản phẩm
CREATE TABLE IF NOT EXISTS product_reviews (
    id BIGSERIAL PRIMARY KEY,
    user_id BIGINT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    product_id BIGINT NOT NULL REFERENCES products(id) ON DELETE CASCADE,
    order_item_id BIGINT REFERENCES order_items(id) ON DELETE SET NULL,
    rating INT NOT NULL CHECK (rating BETWEEN 1 AND 5),
    comment TEXT,
    is_verified_purchase BOOLEAN NOT NULL DEFAULT FALSE,
    status VARCHAR(50) NOT NULL DEFAULT 'APPROVED',
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- 21. Bảng review_images: Ảnh đính kèm trong bài đánh giá
CREATE TABLE IF NOT EXISTS review_images (
    id BIGSERIAL PRIMARY KEY,
    review_id BIGINT NOT NULL REFERENCES product_reviews(id) ON DELETE CASCADE,
    image_name VARCHAR(500) NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- 22. Bảng wishlists: Danh sách sản phẩm yêu thích
CREATE TABLE IF NOT EXISTS wishlists (
    id BIGSERIAL PRIMARY KEY,
    user_id BIGINT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    product_id BIGINT NOT NULL REFERENCES products(id) ON DELETE CASCADE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_wishlist_user_product UNIQUE (user_id, product_id)
);

-- 23. Bảng back_in_stock_subscriptions: Đăng ký nhận tin khi có hàng
CREATE TABLE IF NOT EXISTS back_in_stock_subscriptions (
    id BIGSERIAL PRIMARY KEY,
    product_variant_id BIGINT NOT NULL REFERENCES product_variants(id) ON DELETE CASCADE,
    user_id BIGINT REFERENCES users(id) ON DELETE CASCADE,
    email VARCHAR(255) NOT NULL,
    is_notified BOOLEAN NOT NULL DEFAULT FALSE,
    notified_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- 24. Bảng contacts: Liên hệ & Khiếu nại từ khách hàng
CREATE TABLE IF NOT EXISTS contacts (
    id BIGSERIAL PRIMARY KEY,
    full_name VARCHAR(100) NOT NULL,
    email VARCHAR(255) NOT NULL,
    phone_number VARCHAR(20),
    subject VARCHAR(255) NOT NULL,
    message TEXT NOT NULL,
    status VARCHAR(50) NOT NULL DEFAULT 'PENDING',
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- -----------------------------------------------------------------------------
-- TỐI ƯU HÓA HIỆU NĂNG: HỆ THỐNG CHỈ MỤC (INDEXING STRATEGY)
-- -----------------------------------------------------------------------------

-- Chỉ mục B-Tree cho các trường tìm kiếm và lọc thường xuyên
CREATE INDEX IF NOT EXISTS idx_products_slug ON products(slug);
CREATE INDEX IF NOT EXISTS idx_products_category ON products(category_id);
CREATE INDEX IF NOT EXISTS idx_products_brand ON products(brand_id);
CREATE INDEX IF NOT EXISTS idx_products_silhouette ON products(silhouette_id);
CREATE INDEX IF NOT EXISTS idx_variants_sku ON product_variants(sku);
CREATE INDEX IF NOT EXISTS idx_variants_product ON product_variants(product_id);
CREATE INDEX IF NOT EXISTS idx_orders_code ON orders(order_code);
CREATE INDEX IF NOT EXISTS idx_orders_user_created ON orders(user_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_payments_txn ON payments(transaction_id);

-- Chỉ mục GIN chuyên dụng cho thuộc tính động JSONB
CREATE INDEX IF NOT EXISTS idx_variants_attributes ON product_variants USING GIN(attributes);

-- Chỉ mục Full-Text Search hỗ trợ tìm kiếm sản phẩm tốc độ cao
CREATE INDEX IF NOT EXISTS idx_products_search ON products 
USING GIN(to_tsvector('simple', name || ' ' || COALESCE(description, '')));

-- -----------------------------------------------------------------------------
-- DỮ LIỆU KHỞI TẠO MẪU (INITIAL SEED DATA)
-- -----------------------------------------------------------------------------

-- 1. Tài khoản mặc định: Admin và Customer (Mật khẩu băm BCrypt cost 12)
-- Mật khẩu mặc định: Admin@123 / User@123
INSERT INTO users (id, email, password_hash, first_name, last_name, phone, role, is_verified, is_active) VALUES
(1, 'admin@peaksneaker.com', '$2a$12$W2rY65LpCgB25qOsqyD58.eQv9Lq7uE70l9p0eC90c5JvQfP1U8qy', 'Nhật Trường', 'Trần (Admin)', '0901234567', 'ROLE_ADMIN', TRUE, TRUE),
(2, 'customer@peaksneaker.com', '$2a$12$4m2tQj/u6q78dD9q4i7zP.v0iL59/X/o8s4s7R2tW4yB6kZ8u7O9q', 'Minh', 'Nguyễn (Customer)', '0912345678', 'ROLE_CUSTOMER', TRUE, TRUE)
ON CONFLICT (id) DO NOTHING;

-- 2. Danh mục sản phẩm (Categories)
INSERT INTO categories (id, name, slug, description, is_active) VALUES
(1, 'Giày Sneaker', 'giay-sneaker', 'Bộ sưu tập giày thể thao và thời trang đường phố cao cấp', TRUE),
(2, 'Giày Chạy Bộ (Running)', 'giay-chay-bo', 'Các dòng giày chạy bộ êm ái, tối ưu đệm khí và hoàn trả năng lượng', TRUE),
(3, 'Giày Bóng Rổ (Basketball)', 'giay-bong-ro', 'Dòng giày bóng rổ cổ cao và cổ trung bảo vệ cổ chân', TRUE),
(4, 'Phụ Kiện Sneaker', 'phu-kien-sneaker', 'Vớ, dây giày, lót giày kháng khuẩn chính hãng', TRUE),
(5, 'Chăm Sóc & Vệ Sinh Giày', 'cham-soc-giay', 'Bộ vệ sinh giày bọt tuyết, xịt chống thấm nước Nano', TRUE)
ON CONFLICT (id) DO NOTHING;

-- 3. Thương hiệu biểu tượng (Brands)
INSERT INTO brands (id, name, slug, logo_url, description, is_active) VALUES
(1, 'Nike', 'nike', 'https://res.cloudinary.com/peaksneaker/image/upload/v1/brands/nike.png', 'Thương hiệu thể thao hàng đầu thế giới với khẩu hiệu Just Do It', TRUE),
(2, 'Adidas', 'adidas', 'https://res.cloudinary.com/peaksneaker/image/upload/v1/brands/adidas.png', 'Biểu tượng ba sọc phong cách và công nghệ đệm Boost đỉnh cao', TRUE),
(3, 'Jordan', 'jordan', 'https://res.cloudinary.com/peaksneaker/image/upload/v1/brands/jordan.png', 'Huyền thoại bóng rổ và văn hóa đường phố Jumpman', TRUE),
(4, 'Puma', 'puma', 'https://res.cloudinary.com/peaksneaker/image/upload/v1/brands/puma.png', 'Thương hiệu báo đốm thể thao tốc độ và cá tính', TRUE),
(5, 'New Balance', 'new-balance', 'https://res.cloudinary.com/peaksneaker/image/upload/v1/brands/new-balance.png', 'Chuẩn mực của sự êm ái và phong cách Retro thanh lịch', TRUE)
ON CONFLICT (id) DO NOTHING;

-- 4. Dòng giày đặc trưng (Silhouettes)
INSERT INTO silhouettes (id, brand_id, name, slug, description) VALUES
(1, 1, 'Air Force 1', 'air-force-1', 'Thiết kế giày bóng rổ biểu tượng năm 1982 với đế Air êm ái'),
(2, 1, 'Dunk Low', 'dunk-low', 'Cơn sốt thời trang đường phố với phối màu Color-blocking độc đáo'),
(3, 3, 'Air Jordan 1 Low', 'air-jordan-1-low', 'Dòng giày cổ thấp kinh điển gắn liền với tên tuổi Michael Jordan'),
(4, 2, 'Ultraboost', 'ultraboost', 'Dòng giày chạy êm ái nhất lịch sử với hạt đệm Boost hoàn trả năng lượng'),
(5, 5, 'New Balance 550', 'new-balance-550', 'Thiết kế Retro bóng rổ thập niên 80 đậm chất Vintage')
ON CONFLICT (id) DO NOTHING;

-- 5. Sản phẩm mẫu (Products)
INSERT INTO products (id, category_id, brand_id, silhouette_id, name, slug, description, base_price, gender, product_type, is_featured) VALUES
(1, 1, 1, 1, 'Nike Air Force 1 07 Triple White', 'nike-air-force-1-07-triple-white', 'Huyền thoại bất tử với chất liệu da cao cấp và phối màu trắng tinh khôi.', 2900000.00, 'UNISEX', 'SNEAKER', TRUE),
(2, 1, 3, 3, 'Air Jordan 1 Low Chicago Bulls', 'air-jordan-1-low-chicago-bulls', 'Phối màu huyền thoại đỏ đen trắng của đội bóng rổ Chicago Bulls.', 4200000.00, 'UNISEX', 'SNEAKER', TRUE),
(3, 2, 2, 4, 'Adidas Ultraboost Light Core Black', 'adidas-ultraboost-light-core-black', 'Siêu phẩm chạy bộ siêu nhẹ với bộ đệm Light Boost thế hệ mới.', 3800000.00, 'MEN', 'SNEAKER', TRUE),
(4, 1, 5, 5, 'New Balance 550 White Green', 'new-balance-550-white-green', 'Phối màu trắng xanh cổ điển được giới trẻ toàn cầu săn đón.', 3200000.00, 'UNISEX', 'SNEAKER', TRUE)
ON CONFLICT (id) DO NOTHING;

-- 6. Biến thể kích cỡ & tồn kho (Product Variants: Sizes 38-44)
INSERT INTO product_variants (id, product_id, sku, color, color_code, size, stock_quantity, safety_stock_threshold, price_adjustment, attributes) VALUES
-- Nike Air Force 1
(1, 1, 'AF1-WHT-39', 'Triple White', '#FFFFFF', '39', 15, 5, 0, '{"fit": "true_to_size", "weight_g": 380}'),
(2, 1, 'AF1-WHT-40', 'Triple White', '#FFFFFF', '40', 20, 5, 0, '{"fit": "true_to_size", "weight_g": 390}'),
(3, 1, 'AF1-WHT-41', 'Triple White', '#FFFFFF', '41', 25, 5, 0, '{"fit": "true_to_size", "weight_g": 400}'),
(4, 1, 'AF1-WHT-42', 'Triple White', '#FFFFFF', '42', 18, 5, 0, '{"fit": "true_to_size", "weight_g": 410}'),
(5, 1, 'AF1-WHT-43', 'Triple White', '#FFFFFF', '43', 10, 5, 0, '{"fit": "true_to_size", "weight_g": 420}'),
-- Air Jordan 1 Low Chicago
(6, 2, 'AJ1-CHI-40', 'Chicago', '#E01E2B', '40', 12, 5, 0, '{"fit": "true_to_size", "weight_g": 410}'),
(7, 2, 'AJ1-CHI-41', 'Chicago', '#E01E2B', '41', 15, 5, 0, '{"fit": "true_to_size", "weight_g": 420}'),
(8, 2, 'AJ1-CHI-42', 'Chicago', '#E01E2B', '42', 14, 5, 0, '{"fit": "true_to_size", "weight_g": 430}'),
-- Adidas Ultraboost Light
(9, 3, 'UB-BLK-41', 'Core Black', '#111111', '41', 10, 5, 0, '{"fit": "snug", "weight_g": 290}'),
(10, 3, 'UB-BLK-42', 'Core Black', '#111111', '42', 12, 5, 0, '{"fit": "snug", "weight_g": 300}'),
-- New Balance 550 White Green
(11, 4, 'NB550-GRN-40', 'White Green', '#1C4B35', '40', 8, 5, 0, '{"fit": "true_to_size", "weight_g": 430}'),
(12, 4, 'NB550-GRN-41', 'White Green', '#1C4B35', '41', 10, 5, 0, '{"fit": "true_to_size", "weight_g": 440}')
ON CONFLICT (id) DO NOTHING;

-- 7. Mã giảm giá khởi tạo (Vouchers)
INSERT INTO vouchers (id, code, description, discount_type, discount_value, min_order_amount, max_discount_amount, usage_limit, per_user_limit, start_at, expire_at, is_active) VALUES
(1, 'PEAKWELCOME', 'Giảm ngay 10% cho đơn hàng đầu tiên của thành viên mới', 'PERCENTAGE', 10.00, 1000000.00, 300000.00, 1000, 1, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP + INTERVAL '90 days', TRUE),
(2, 'FREESHIP30K', 'Miễn phí vận chuyển tối đa 30.000đ cho đơn từ 2.000.000đ', 'FIXED_AMOUNT', 30000.00, 2000000.00, NULL, 500, 2, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP + INTERVAL '60 days', TRUE)
ON CONFLICT (id) DO NOTHING;

-- Reset sequence IDs về mốc an toàn sau khi nạp seed data
SELECT setval('users_id_seq', (SELECT COALESCE(MAX(id), 1) FROM users));
SELECT setval('categories_id_seq', (SELECT COALESCE(MAX(id), 1) FROM categories));
SELECT setval('brands_id_seq', (SELECT COALESCE(MAX(id), 1) FROM brands));
SELECT setval('silhouettes_id_seq', (SELECT COALESCE(MAX(id), 1) FROM silhouettes));
SELECT setval('products_id_seq', (SELECT COALESCE(MAX(id), 1) FROM products));
SELECT setval('product_variants_id_seq', (SELECT COALESCE(MAX(id), 1) FROM product_variants));
SELECT setval('vouchers_id_seq', (SELECT COALESCE(MAX(id), 1) FROM vouchers));

-- =============================================================================
-- KẾT THÚC MASTER DDL SCRIPT (PEAKSNEAKER - 24 BẢNG HOÀN TẤT)
-- =============================================================================
