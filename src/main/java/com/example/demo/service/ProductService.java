package com.example.demo.service;

import com.example.demo.dto.PageResponse;
import com.example.demo.dto.ProductDtos.BrandResponse;
import com.example.demo.dto.ProductDtos.ProductFilter;
import com.example.demo.dto.ProductDtos.ProductRequest;
import com.example.demo.dto.ProductDtos.ProductResponse;
import com.example.demo.entity.Product;
import com.example.demo.entity.ProductImage;
import com.example.demo.entity.ProductStatus;
import com.example.demo.exception.ApiException;
import com.example.demo.repository.BrandRepository;
import com.example.demo.repository.CategoryRepository;
import com.example.demo.repository.ProductRepository;
import com.example.demo.util.SlugUtil;
import jakarta.persistence.criteria.Predicate;
import java.util.ArrayList;
import java.util.List;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Pageable;
import org.springframework.data.domain.Sort;
import org.springframework.data.jpa.domain.Specification;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
public class ProductService {

    private final ProductRepository productRepository;
    private final CategoryRepository categoryRepository;
    private final BrandRepository brandRepository;

    // ===================== KHÁCH HÀNG =====================

    @Transactional(readOnly = true)
    public PageResponse<ProductResponse> search(ProductFilter filter, String sort, int page, int size) {
        Pageable pageable = PageRequest.of(Math.max(page, 0), Math.min(Math.max(size, 1), 50), resolveSort(sort));
        Page<Product> result = productRepository.findAll(toSpec(filter), pageable);
        return PageResponse.of(result, ProductResponse::from);
    }

    @Transactional(readOnly = true)
    public ProductResponse getPublicById(Long id) {
        Product p = findOrThrow(id);
        if (p.getStatus() != ProductStatus.ACTIVE) {
            throw new ApiException(HttpStatus.NOT_FOUND, "Không tìm thấy sản phẩm");
        }
        return ProductResponse.from(p);
    }

    @Transactional(readOnly = true)
    public List<BrandResponse> getBrands() {
        return brandRepository.findAllByOrderByNameAsc().stream().map(BrandResponse::from).toList();
    }

    // ===================== QUẢN TRỊ =====================

    @Transactional(readOnly = true)
    public ProductResponse getAnyById(Long id) {
        return ProductResponse.from(findOrThrow(id));
    }

    @Transactional
    public ProductResponse create(ProductRequest req) {
        if (productRepository.existsBySku(req.sku())) {
            throw new ApiException(HttpStatus.CONFLICT, "SKU đã tồn tại");
        }
        Product p = new Product();
        apply(p, req);
        p.setSlug(SlugUtil.slugify(req.name() + " " + req.sku()));
        p.setStatus(req.status() != null ? req.status() : ProductStatus.ACTIVE);
        return ProductResponse.from(productRepository.save(p));
    }

    @Transactional
    public ProductResponse update(Long id, ProductRequest req) {
        Product p = findOrThrow(id);
        if (productRepository.existsBySkuAndIdNot(req.sku(), id)) {
            throw new ApiException(HttpStatus.CONFLICT, "SKU đã tồn tại");
        }
        apply(p, req);
        if (req.status() != null) {
            p.setStatus(req.status());
        }
        return ProductResponse.from(productRepository.save(p));
    }

    /** Xóa mềm: chuyển sang INACTIVE vì sản phẩm có thể đang nằm trong giỏ hàng/đơn hàng (ràng buộc khóa ngoại). */
    @Transactional
    public void delete(Long id) {
        Product p = findOrThrow(id);
        p.setStatus(ProductStatus.INACTIVE);
        productRepository.save(p);
    }

    // ===================== HỖ TRỢ =====================

    private Product findOrThrow(Long id) {
        return productRepository.findById(id)
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "Không tìm thấy sản phẩm"));
    }

    private void apply(Product p, ProductRequest r) {
        p.setCategory(categoryRepository.findById(r.categoryId())
                .orElseThrow(() -> new ApiException(HttpStatus.BAD_REQUEST, "Danh mục không tồn tại")));
        p.setBrand(brandRepository.findById(r.brandId())
                .orElseThrow(() -> new ApiException(HttpStatus.BAD_REQUEST, "Thương hiệu không tồn tại")));
        p.setSku(r.sku().trim());
        p.setName(r.name().trim());
        p.setPrice(r.price());
        p.setOriginalPrice(r.originalPrice());
        p.setGender(r.gender());
        p.setFragranceNotes(r.fragranceNotes());
        p.setVolume(r.volume() != null ? r.volume() : "100ml");
        p.setConcentration(r.concentration());
        p.setDescription(r.description());
        p.setStock(r.stock());
        p.setFeatured(Boolean.TRUE.equals(r.featured()));

        if (r.imageUrls() != null) {            // null = giữ nguyên ảnh cũ
            p.getImages().clear();
            for (int i = 0; i < r.imageUrls().size(); i++) {
                ProductImage img = new ProductImage();
                img.setProduct(p);
                img.setImageUrl(r.imageUrls().get(i));
                img.setPrimaryImage(i == 0);
                p.getImages().add(img);
            }
        }
    }

    private Sort resolveSort(String sort) {
        if (sort == null) {
            return Sort.by(Sort.Direction.DESC, "createdAt");
        }
        return switch (sort) {
            case "price_asc" -> Sort.by(Sort.Direction.ASC, "price");
            case "price_desc" -> Sort.by(Sort.Direction.DESC, "price");
            case "name" -> Sort.by(Sort.Direction.ASC, "name");
            default -> Sort.by(Sort.Direction.DESC, "createdAt");
        };
    }

    private Specification<Product> toSpec(ProductFilter f) {
        return (root, query, cb) -> {
            List<Predicate> ps = new ArrayList<>();
            if (f.status() != null) {
                ps.add(cb.equal(root.get("status"), f.status()));
            }
            if (f.keyword() != null && !f.keyword().isBlank()) {
                String like = "%" + f.keyword().trim().toLowerCase() + "%";
                ps.add(cb.or(
                        cb.like(cb.lower(root.get("name")), like),
                        cb.like(cb.lower(root.get("fragranceNotes")), like),
                        cb.like(cb.lower(root.get("sku")), like)));
            }
            if (f.brandId() != null) {
                ps.add(cb.equal(root.get("brand").get("id"), f.brandId()));
            }
            if (f.categoryId() != null) {
                ps.add(cb.equal(root.get("category").get("id"), f.categoryId()));
            }
            if (f.gender() != null) {
                ps.add(cb.equal(root.get("gender"), f.gender()));
            }
            if (f.minPrice() != null) {
                ps.add(cb.greaterThanOrEqualTo(root.get("price"), f.minPrice()));
            }
            if (f.maxPrice() != null) {
                ps.add(cb.lessThanOrEqualTo(root.get("price"), f.maxPrice()));
            }
            if (f.featured() != null) {
                ps.add(cb.equal(root.get("featured"), f.featured()));
            }
            return cb.and(ps.toArray(new Predicate[0]));
        };
    }
}
