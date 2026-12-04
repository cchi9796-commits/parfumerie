# Parfumerie Backend (Spring Boot + MySQL + JWT)

Java 17 · Spring Boot (theo `pom.xml` của bạn) · Spring Security + JWT · Spring Data JPA · MySQL

## 1. Chạy dự án (IntelliJ IDEA)

- [ ] Cài MySQL 8.0.16+ (cần để CHECK constraint hoạt động)
- [ ] Nếu đã chạy `database.sql` cũ: `DROP DATABASE parfumerie;` rồi chạy file `database.sql` mới trong zip này (có thêm bảng `brands`)
- [ ] Mở `src/main/resources/application.properties`, sửa `spring.datasource.password` (hoặc đặt biến môi trường `DB_PASSWORD`)
- [ ] Đổi `app.jwt.secret` (>= 32 ký tự) và thông tin ngân hàng `app.bank.*` (hiện là số tài khoản giả)
- [ ] Mở project bằng IntelliJ (chọn thư mục chứa `pom.xml`), chờ Maven tải thư viện, chạy `DemoApplication`
- [ ] Lần chạy đầu tự tạo admin: `admin@parfumerie.vn` / `Admin@123` (đổi trong `application.properties`)

Frontend: copy các file `.html/.css/.js` vào `src/main/resources/static/` rồi mở `http://localhost:8080/index.html`
(hoặc chạy bằng Live Server, CORS đã cho phép `localhost` mọi cổng). Không mở HTML bằng cách bấm đúp (`file://`) vì trình duyệt sẽ chặn gọi API.

## 2. Xác thực

Đăng nhập/đăng ký trả về `token`. Mọi API cần đăng nhập gửi kèm header:
`Authorization: Bearer <token>`

Lỗi luôn có dạng `{ "status": 400, "message": "...", "errors": { "tenTruong": "..." } }`
(`errors` chỉ có khi lỗi validate).

## 3. Danh sách API (khớp 5 nhóm chức năng cốt lõi)

### Nhóm 1 - Tài khoản
| Method | URL | Quyền | Ghi chú |
|---|---|---|---|
| POST | `/api/auth/register` | công khai | `{fullName,email,password,phone?}` -> 201 + token |
| POST | `/api/auth/login` | công khai | `{email,password}` -> token + user |
| POST | `/api/auth/logout` | đăng nhập | JWT stateless: frontend tự xóa token |
| GET | `/api/users/me` | đăng nhập | xem thông tin |
| PUT | `/api/users/me` | đăng nhập | `{fullName,phone?}` cập nhật thông tin |
| PUT | `/api/users/me/password` | đăng nhập | `{currentPassword,newPassword}` |

### Nhóm 2 - Xem / tìm kiếm / lọc sản phẩm
| Method | URL | Ghi chú |
|---|---|---|
| GET | `/api/products` | tham số: `keyword, brandId, categoryId, gender(NAM/NU/UNISEX), minPrice, maxPrice, featured, sort(price_asc/price_desc/name/newest), page, size` |
| GET | `/api/products/{id}` | chi tiết |
| GET | `/api/brands` | danh sách thương hiệu cho bộ lọc |

Ví dụ: `/api/products?gender=NAM&brandId=1&sort=price_asc&page=0&size=12`
Kết quả: `{content:[...], page, size, totalElements, totalPages}`

### Nhóm 3 - Giỏ hàng (đăng nhập)
| Method | URL | Body |
|---|---|---|
| GET | `/api/cart` | |
| POST | `/api/cart/items` | `{productId, quantity}` (cộng dồn nếu đã có) |
| PUT | `/api/cart/items/{itemId}` | `{quantity}` |
| DELETE | `/api/cart/items/{itemId}` | |
| DELETE | `/api/cart` | xóa hết |

Mọi API giỏ hàng trả về `{items:[{itemId,productId,name,volume,image,unitPrice,quantity,stock,lineTotal}], totalQuantity, subtotal}`

### Nhóm 4 - Đặt hàng & quản lý đơn
| Method | URL | Quyền | Ghi chú |
|---|---|---|---|
| POST | `/api/orders` | đăng nhập | `{recipientName,recipientPhone,shippingAddress,paymentMethod(COD/BANK_TRANSFER),note?}` đặt hàng từ giỏ |
| GET | `/api/orders` | đăng nhập | đơn của tôi |
| GET | `/api/orders/{id}` | đăng nhập | chi tiết (kèm `history`, `bankTransfer`) |
| PUT | `/api/orders/{id}/cancel` | đăng nhập | chỉ khi đang `PENDING` |
| GET | `/api/admin/orders?status=&page=&size=` | ADMIN | tất cả đơn |
| GET | `/api/admin/orders/{id}` | ADMIN | |
| PUT | `/api/admin/orders/{id}/status` | ADMIN | `{status,note?}` |
| PUT | `/api/admin/orders/{id}/payment-status` | ADMIN | `{paymentStatus: PAID/UNPAID/REFUNDED}` xác nhận đã nhận chuyển khoản |

Luồng trạng thái: `PENDING -> CONFIRMED -> SHIPPING -> DELIVERED`, hủy được ở `PENDING/CONFIRMED`.
Đặt hàng sẽ trừ kho; hủy đơn sẽ hoàn kho. COD tự chuyển `PAID` khi `DELIVERED`.
Phí ship 30.000đ, miễn phí từ 1.000.000đ (chỉnh trong `application.properties`).
Với `BANK_TRANSFER`, response có `bankTransfer.qrUrl` (ảnh VietQR đúng số tiền và nội dung = `orderCode`) để trang checkout hiển thị.

### Nhóm 5 - Quản trị sản phẩm (ADMIN)
| Method | URL | Ghi chú |
|---|---|---|
| GET | `/api/admin/products` | thấy cả sản phẩm `INACTIVE`, lọc thêm `status` |
| GET | `/api/admin/products/{id}` | |
| POST | `/api/admin/products` | xem body mẫu bên dưới |
| PUT | `/api/admin/products/{id}` | cùng body; `imageUrls` bỏ trống = giữ ảnh cũ |
| DELETE | `/api/admin/products/{id}` | xóa mềm -> `INACTIVE` (vì còn ràng buộc với giỏ/đơn hàng) |

```json
{
  "categoryId": 1, "brandId": 1, "sku": "PAR-007", "name": "Noir Absolu",
  "price": 3200000, "originalPrice": 3600000, "gender": "NAM",
  "fragranceNotes": "Gỗ Tuyết Tùng & Da", "volume": "100ml", "concentration": "Eau de Parfum",
  "description": "Mô tả...", "stock": 25, "featured": false, "status": "ACTIVE",
  "imageUrls": ["https://.../anh-chinh.jpg", "https://.../anh-phu.jpg"]
}
```

## 4. Thử nhanh bằng curl / Postman

```bash
# 1. Đăng nhập admin
curl -X POST localhost:8080/api/auth/login -H "Content-Type: application/json" \
  -d '{"email":"admin@parfumerie.vn","password":"Admin@123"}'

# 2. Xem sản phẩm nam, giá tăng dần
curl "localhost:8080/api/products?gender=NAM&sort=price_asc"

# 3. Đăng ký khách -> lấy token -> thêm giỏ -> đặt hàng
curl -X POST localhost:8080/api/auth/register -H "Content-Type: application/json" \
  -d '{"fullName":"Nguyen Van A","email":"a@gmail.com","password":"123456"}'
curl -X POST localhost:8080/api/cart/items -H "Authorization: Bearer TOKEN" \
  -H "Content-Type: application/json" -d '{"productId":1,"quantity":2}'
curl -X POST localhost:8080/api/orders -H "Authorization: Bearer TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"recipientName":"Nguyen Van A","recipientPhone":"0901234567","shippingAddress":"Hà Nội","paymentMethod":"BANK_TRANSFER"}'

# 4. Khách gọi API admin phải bị 403
curl -i localhost:8080/api/admin/orders -H "Authorization: Bearer TOKEN_KHACH"
```

## 5. Cấu trúc thư mục

```
config/      AppProperties, SecurityConfig, DataInitializer (tạo admin)
security/    JwtService, JwtAuthFilter, CustomUserDetailsService, CurrentUser
entity/      User, Category, Brand, Product, ProductImage, Cart, CartItem,
             CustomerOrder (bảng orders), OrderItem, OrderStatusHistory + các enum
repository/  Spring Data JPA
dto/         request/response dạng record (có validate)
service/     nghiệp vụ (@Transactional)
controller/  REST API
exception/   ApiException + GlobalExceptionHandler
```

## 6. Những gì đã đổi so với file gốc của bạn

- `pom.xml`: sửa thẻ `<n>demo</n>` thành `<name>demo</name>`; phần còn lại giữ nguyên.
- `database.sql`: thêm bảng `brands` + cột `products.brand_id`; seed thêm 3 thương hiệu giả lập và ảnh sản phẩm; PAR-004/005/006 đổi thành bản 50ml để không trùng hệt PAR-001/002/003 (100ml).
- Entity đặt tên `CustomerOrder` (không dùng `Order`) vì ORDER là từ khóa của JPQL.
- Các bảng `addresses`, `payments`, `reviews` chưa dùng trong backend (không nằm trong 5 nhóm chức năng).

## 7. Chưa làm

- Admin thêm/sửa thương hiệu (hiện thêm bằng SQL), quên mật khẩu, đăng nhập Google/Facebook
- Thanh toán `ONLINE` (đang từ chối), tự động xác nhận chuyển khoản qua webhook (hiện admin bấm xác nhận)
- Upload ảnh (hiện dùng URL ảnh)
