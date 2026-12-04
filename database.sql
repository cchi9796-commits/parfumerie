DROP DATABASE IF EXISTS parfumerie;

CREATE DATABASE parfumerie
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE parfumerie;

SET NAMES utf8mb4;
SET FOREIGN_KEY_CHECKS = 0;

-- 1. USERS
CREATE TABLE users (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    full_name VARCHAR(120) NOT NULL,
    email VARCHAR(150) NOT NULL UNIQUE,
    password VARCHAR(255) NOT NULL,
    phone VARCHAR(30) NULL,
    address VARCHAR(255) NULL,
    role VARCHAR(30) NOT NULL DEFAULT 'USER',
    status VARCHAR(30) NOT NULL DEFAULT 'ACTIVE',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 2. CATEGORIES
CREATE TABLE categories (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(120) NOT NULL,
    slug VARCHAR(140) NOT NULL UNIQUE,
    description VARCHAR(500) NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 3. BRANDS
CREATE TABLE brands (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(120) NOT NULL,
    slug VARCHAR(140) NOT NULL UNIQUE,
    country VARCHAR(80) NULL,
    description VARCHAR(500) NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 4. PRODUCTS
CREATE TABLE products (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    category_id BIGINT NOT NULL,
    brand_id BIGINT NOT NULL,
    sku VARCHAR(60) NOT NULL UNIQUE,
    name VARCHAR(200) NOT NULL,
    slug VARCHAR(220) NOT NULL UNIQUE,
    description TEXT NULL,
    price DECIMAL(12,2) NOT NULL,
    original_price DECIMAL(12,2) NULL,
    stock_quantity INT NOT NULL DEFAULT 50,
    gender VARCHAR(20) NOT NULL DEFAULT 'UNISEX',
    concentration VARCHAR(50) NULL DEFAULT 'Eau de Parfum',
    fragrance_notes VARCHAR(500) NULL,
    volume VARCHAR(30) NULL DEFAULT '100ml',
    is_featured BOOLEAN NOT NULL DEFAULT FALSE,
    status VARCHAR(30) NOT NULL DEFAULT 'ACTIVE',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    CONSTRAINT fk_products_category FOREIGN KEY (category_id) REFERENCES categories(id) ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_products_brand FOREIGN KEY (brand_id) REFERENCES brands(id) ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 5. PRODUCT IMAGES
CREATE TABLE product_images (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    product_id BIGINT NOT NULL,
    image_url VARCHAR(500) NOT NULL,
    alt_text VARCHAR(200) NULL,
    is_primary BOOLEAN NOT NULL DEFAULT FALSE,
    sort_order INT NOT NULL DEFAULT 0,
    CONSTRAINT fk_product_images_product FOREIGN KEY (product_id) REFERENCES products(id) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 6. CARTS & CART ITEMS
CREATE TABLE carts (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    user_id BIGINT NULL UNIQUE,
    session_key VARCHAR(120) NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    CONSTRAINT fk_carts_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE cart_items (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    cart_id BIGINT NOT NULL,
    product_id BIGINT NOT NULL,
    quantity INT NOT NULL DEFAULT 1,
    unit_price DECIMAL(12,2) NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    UNIQUE KEY uq_cart_product (cart_id, product_id),
    CONSTRAINT fk_cart_items_cart FOREIGN KEY (cart_id) REFERENCES carts(id) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_cart_items_product FOREIGN KEY (product_id) REFERENCES products(id) ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 7. ORDERS, ORDER ITEMS, ORDER STATUS HISTORY & PAYMENTS
CREATE TABLE orders (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    order_code VARCHAR(50) NOT NULL UNIQUE,
    user_id BIGINT NULL,
    customer_name VARCHAR(120) NOT NULL,
    customer_phone VARCHAR(30) NOT NULL,
    customer_email VARCHAR(150) NULL,
    shipping_address VARCHAR(255) NOT NULL,
    note VARCHAR(500) NULL,
    subtotal_amount DECIMAL(12,2) NOT NULL DEFAULT 0,
    shipping_fee DECIMAL(12,2) NOT NULL DEFAULT 0,
    total_amount DECIMAL(12,2) NOT NULL DEFAULT 0,
    status VARCHAR(30) NOT NULL DEFAULT 'PENDING',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    CONSTRAINT fk_orders_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE order_items (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    order_id BIGINT NOT NULL,
    product_id BIGINT NOT NULL,
    product_name VARCHAR(200) NOT NULL,
    volume VARCHAR(30) NULL,
    quantity INT NOT NULL DEFAULT 1,
    unit_price DECIMAL(12,2) NOT NULL,
    line_total DECIMAL(12,2) NOT NULL,
    CONSTRAINT fk_order_items_order FOREIGN KEY (order_id) REFERENCES orders(id) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_order_items_product FOREIGN KEY (product_id) REFERENCES products(id) ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE order_status_history (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    order_id BIGINT NOT NULL,
    status VARCHAR(30) NOT NULL,
    note VARCHAR(255) NULL,
    changed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_order_history_order FOREIGN KEY (order_id) REFERENCES orders(id) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE payments (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    order_id BIGINT NOT NULL,
    payment_method VARCHAR(50) NOT NULL DEFAULT 'COD',
    amount DECIMAL(12,2) NOT NULL,
    status VARCHAR(30) NOT NULL DEFAULT 'UNPAID',
    transaction_ref VARCHAR(120) NULL,
    paid_at TIMESTAMP NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_payments_order FOREIGN KEY (order_id) REFERENCES orders(id) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 8. REVIEWS
CREATE TABLE reviews (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    product_id BIGINT NOT NULL,
    user_id BIGINT NULL,
    reviewer_name VARCHAR(120) NOT NULL,
    rating INT NOT NULL DEFAULT 5,
    comment TEXT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_reviews_product FOREIGN KEY (product_id) REFERENCES products(id) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_reviews_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

SET FOREIGN_KEY_CHECKS = 1;

-- =========================================================
-- DỮ LIỆU MẪU: CATEGORIES (6 danh mục)
-- =========================================================
INSERT INTO categories (id, name, slug, description) VALUES
(1, 'Nước Hoa Nam', 'nuoc-hoa-nam', 'Hương thơm nam tính, lịch lãm và cuốn hút'),
(2, 'Nước Hoa Nữ', 'nuoc-hoa-nu', 'Hương thơm tinh tế, quyến rũ và sang trọng'),
(3, 'Nước Hoa Unisex', 'nuoc-hoa-unisex', 'Hương thơm phi giới tính, cá tính và hiện đại'),
(4, 'Nước Hoa Niche', 'nuoc-hoa-niche', 'Dòng nước hoa nghệ thuật chế tác độc bản'),
(5, 'Nước Hoa Chiết', 'nuoc-hoa-chiet', 'Dung tích nhỏ gọn tiện lợi mang theo và trải nghiệm'),
(6, 'Giftset & Fullsize', 'giftset-fullsize', 'Phiên bản fullsize và hộp quà cao cấp');

-- =========================================================
-- DỮ LIỆU MẪU: BRANDS (25 hãng nước hoa)
-- =========================================================
INSERT INTO brands (id, name, slug, country, description) VALUES
(1,  'Chanel', 'chanel', 'Pháp', 'Biểu tượng nước hoa cổ điển và hiện đại từ Paris'),
(2,  'Dior', 'dior', 'Pháp', 'Nhà mốt xa xỉ với các dòng hương biểu tượng'),
(3,  'Tom Ford', 'tom-ford', 'Mỹ', 'Phong cách sang trọng, gợi cảm và táo bạo'),
(4,  'Le Labo', 'le-labo', 'Mỹ', 'Nước hoa thủ công mang đậm dấu ấn cá nhân'),
(5,  'Creed', 'creed', 'Anh / Pháp', 'Di sản chế tác nước hoa lâu đời dành cho giới tinh hoa'),
(6,  'Maison Francis Kurkdjian', 'maison-francis-kurkdjian', 'Pháp', 'Nước hoa haute parfumerie tinh xảo'),
(7,  'Parfums de Marly', 'parfums-de-marly', 'Pháp', 'Lấy cảm hứng từ tinh thần hoàng gia Pháp thế kỷ 18'),
(8,  'Yves Saint Laurent', 'yves-saint-laurent', 'Pháp', 'Trẻ trung, phóng khoáng và quyến rũ'),
(9,  'Gucci', 'gucci', 'Ý', 'Đa sắc màu, lãng mạn và giàu tính nghệ thuật'),
(10, 'Jo Malone London', 'jo-malone-london', 'Anh', 'Tinh tế, thanh lịch và dễ dàng layer mùi hương'),
(11, 'Byredo', 'byredo', 'Thụy Điển', 'Tối giản Bắc Âu kết hợp ký ức và cảm xúc'),
(12, 'Diptyque', 'diptyque', 'Pháp', 'Hương thơm thiên nhiên và nghệ thuật kể chuyện'),
(13, 'Kilian Paris', 'kilian-paris', 'Pháp', 'Xa xỉ, gợi cảm và đậm chất evening'),
(14, 'Versace', 'versace', 'Ý', 'Rực rỡ, năng động và đậm chất Địa Trung Hải'),
(15, 'Giorgio Armani', 'giorgio-armani', 'Ý', 'Thanh lịch, tự nhiên và chuẩn mực'),
(16, 'Lancôme', 'lancome', 'Pháp', 'Nữ tính, ngọt ngào và rạng rỡ'),
(17, 'Hermès', 'hermes', 'Pháp', 'Đẳng cấp thủ công và tinh thần tự do'),
(18, 'Bvlgari', 'bvlgari', 'Ý', 'Quý phái, trầm ấm và trang nhã'),
(19, 'Burberry', 'burberry', 'Anh', 'Cổ điển Anh quốc pha nét hiện đại'),
(20, 'Calvin Klein', 'calvin-klein', 'Mỹ', 'Tươi mát, tối giản và dễ dùng hằng ngày'),
(21, 'Narciso Rodriguez', 'narciso-rodriguez', 'Mỹ', 'Xạ hương đặc trưng, mềm mại và sâu lắng'),
(22, 'Maison Margiela', 'maison-margiela', 'Pháp', 'Dòng Replica tái hiện khoảnh khắc và ký ức'),
(23, 'Amouage', 'amouage', 'Oman', 'Hương trầm, gia vị và nhựa thơm phương Đông xa xỉ'),
(24, 'Xerjoff', 'xerjoff', 'Ý', 'Nước hoa niche Ý sang trọng và bung tỏa mạnh mẽ'),
(25, 'Nishane', 'nishane', 'Thổ Nhĩ Kỳ', 'Niche hiện đại với độ lưu hương ấn tượng');

-- =========================================================
-- DỮ LIỆU MẪU: 120 SẢN PHẨM NƯỚC HOA (25 hãng x nhiều dòng)
-- =========================================================
INSERT INTO products (
    category_id, brand_id, sku, name, slug, description, price, original_price,
    stock_quantity, gender, concentration, fragrance_notes, volume, is_featured, status
)
WITH RECURSIVE seq(n) AS (
    SELECT 1
    UNION ALL
    SELECT n + 1 FROM seq WHERE n < 120
),
calc AS (
    SELECT
        n,
        ((n - 1) % 25) + 1 AS b_id,
        ((n - 1) % 5) + 1 AS idx_in_brand,
        CASE ((n - 1) % 3)
            WHEN 0 THEN 1
            WHEN 1 THEN 2
            ELSE 3
        END AS c_id,
        CASE ((n - 1) % 3)
            WHEN 0 THEN 'NAM'
            WHEN 1 THEN 'NU'
            ELSE 'UNISEX'
        END AS g_val,
        CASE ((n - 1) % 4)
            WHEN 0 THEN 'Eau de Parfum'
            WHEN 1 THEN 'Parfum / Extrait'
            WHEN 2 THEN 'Eau de Toilette'
            ELSE 'Eau de Parfum Intense'
        END AS conc_val,
        CASE ((n - 1) % 4)
            WHEN 0 THEN '100ml'
            WHEN 1 THEN '75ml'
            WHEN 2 THEN '50ml'
            ELSE '10ml'
        END AS vol_val,
        (1650000 + ((n * 137000) % 7200000)) AS base_price
    FROM seq
)
SELECT
    calc.c_id AS category_id,
    calc.b_id AS brand_id,
    CONCAT('PRF-', LPAD(calc.n, 3, '0')) AS sku,
    CONCAT(
        b.name, ' ',
        CASE calc.idx_in_brand
            WHEN 1 THEN 'Noir Absolu'
            WHEN 2 THEN 'Lumière d''Or'
            WHEN 3 THEN 'Velours & Ambre'
            WHEN 4 THEN 'Santal Mystique'
            ELSE 'Fleur de Nuit'
        END,
        ' ',
        calc.conc_val,
        ' #',
        LPAD(calc.n, 2, '0')
    ) AS name,
    CONCAT(
        b.slug, '-',
        CASE calc.idx_in_brand
            WHEN 1 THEN 'noir-absolu'
            WHEN 2 THEN 'lumiere-dor'
            WHEN 3 THEN 'velours-ambre'
            WHEN 4 THEN 'santal-mystique'
            ELSE 'fleur-de-nuit'
        END,
        '-',
        calc.n
    ) AS slug,
    CONCAT(
        'Phiên bản nước hoa chính hãng từ ', b.name,
        ', phù hợp sử dụng hàng ngày, đi làm hoặc dự tiệc.'
    ) AS description,
    ROUND(calc.base_price, -3) AS price,
    ROUND(calc.base_price * 1.15, -3) AS original_price,
    25 + ((calc.n * 7) % 75) AS stock_quantity,
    calc.g_val AS gender,
    calc.conc_val AS concentration,
    CASE ((calc.n - 1) % 6)
        WHEN 0 THEN 'Cam Bergamot, Tiêu Đen, Gỗ Tuyết Tùng, Hổ Phách'
        WHEN 1 THEN 'Hoa Hồng Damask, Quả Vải, Xạ Hương Trắng, Vanille'
        WHEN 2 THEN 'Gỗ Đàn Hương, Bạch Đậu Khấu, Hoa Diên Vĩ, Da Thuộc'
        WHEN 3 THEN 'Trà Xanh, Cam Quýt, Cỏ Hương Bài, Long Diên Hương'
        WHEN 4 THEN 'Quả Sung, Hoa Nhài Sambac, Gỗ Trầm, Đậu Tonka'
        ELSE 'Oải Hương, Lê Chín, Rêu Sồi, Hổ Phách Ấm'
    END AS fragrance_notes,
    calc.vol_val AS volume,
    CASE WHEN calc.n <= 12 THEN TRUE ELSE FALSE END AS is_featured,
    'ACTIVE' AS status
FROM calc
JOIN brands b ON b.id = calc.b_id;

-- =========================================================
-- DỮ LIỆU MẪU: HÌNH ẢNH CHO TẤT CẢ 120 SẢN PHẨM
-- =========================================================
INSERT INTO product_images (product_id, image_url, alt_text, is_primary, sort_order)
SELECT
    p.id,
    CASE ((p.id - 1) % 6)
        WHEN 0 THEN 'https://images.unsplash.com/photo-1541643600914-78b084683601?auto=format&fit=crop&w=800&q=80'
        WHEN 1 THEN 'https://images.unsplash.com/photo-1594035910387-fea47794261f?auto=format&fit=crop&w=800&q=80'
        WHEN 2 THEN 'https://images.unsplash.com/photo-1588405748880-12d1d2a59f75?auto=format&fit=crop&w=800&q=80'
        WHEN 3 THEN 'https://images.unsplash.com/photo-1523293182086-7651a899d37f?auto=format&fit=crop&w=800&q=80'
        WHEN 4 THEN 'https://images.unsplash.com/photo-1592945403244-b3fbafd7f539?auto=format&fit=crop&w=800&q=80'
        ELSE 'https://images.unsplash.com/photo-1563170351-be82bc888aa4?auto=format&fit=crop&w=800&q=80'
    END AS image_url,
    p.name AS alt_text,
    TRUE AS is_primary,
    1 AS sort_order
FROM products p;

-- Thêm ảnh phụ thứ 2 cho 40 sản phẩm đầu để gallery có nhiều góc ảnh
INSERT INTO product_images (product_id, image_url, alt_text, is_primary, sort_order)
SELECT
    p.id,
    CASE ((p.id - 1) % 4)
        WHEN 0 THEN 'https://images.unsplash.com/photo-1585386959984-a4155224a1ad?auto=format&fit=crop&w=800&q=80'
        WHEN 1 THEN 'https://images.unsplash.com/photo-1615634260167-c8cdede054de?auto=format&fit=crop&w=800&q=80'
        WHEN 2 THEN 'https://images.unsplash.com/photo-1547887537-6158d64c35b3?auto=format&fit=crop&w=800&q=80'
        ELSE 'https://images.unsplash.com/photo-1595425970377-c9703cf48b6d?auto=format&fit=crop&w=800&q=80'
    END AS image_url,
    CONCAT(p.name, ' - Góc nhìn chi tiết') AS alt_text,
    FALSE AS is_primary,
    2 AS sort_order
FROM products p
WHERE p.id <= 40;

-- =========================================================
-- KIỂM TRA NHANH SAU KHI CHẠY
-- =========================================================
SELECT COUNT(*) AS tong_so_hang FROM brands;
SELECT COUNT(*) AS tong_so_san_pham FROM products;
SELECT COUNT(*) AS tong_so_anh FROM product_images;

USE parfumerie;

USE parfumerie;

ALTER TABLE products
  ADD COLUMN stock INT NOT NULL DEFAULT 50 AFTER original_price;

UPDATE products
SET stock = COALESCE(stock_quantity, 50);

USE parfumerie;

ALTER TABLE product_images
  ADD COLUMN created_at TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP;

USE parfumerie;

USE parfumerie;

ALTER TABLE brands
  ADD COLUMN logo_url VARCHAR(500) NULL AFTER description;