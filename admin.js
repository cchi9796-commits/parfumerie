let ordersPage = 0;
let productsPage = 0;

document.addEventListener('DOMContentLoaded', async () => {
  if (!requireLogin('admin.html')) return;

  // Verify admin role
  try {
    const user = await api('/api/users/me');
    if (user.role !== 'ADMIN') {
      showToast('Bạn không có quyền truy cập trang quản trị', 'error');
      setTimeout(() => (window.location.href = 'index.html'), 1000);
      return;
    }
    saveAuth(getToken(), user);
  } catch (err) {
    if (err.status === 401) {
      setTimeout(() => (window.location.href = 'auth.html?redirect=admin.html'), 800);
    }
    return;
  }

  loadAdminOrders();

  document.getElementById('product-form')?.addEventListener('submit', saveProduct);
});

function switchTab(tab) {
  const ordersPanel = document.getElementById('panel-orders');
  const productsPanel = document.getElementById('panel-products');
  const tabOrders = document.getElementById('tab-orders');
  const tabProducts = document.getElementById('tab-products');

  if (tab === 'orders') {
    ordersPanel.classList.remove('hidden');
    productsPanel.classList.add('hidden');
    tabOrders.className = 'px-4 py-2 text-sm font-semibold rounded transition bg-gold text-black';
    tabProducts.className = 'px-4 py-2 text-sm font-semibold rounded transition text-gray-400 hover:text-gold';
    loadAdminOrders();
  } else {
    ordersPanel.classList.add('hidden');
    productsPanel.classList.remove('hidden');
    tabProducts.className = 'px-4 py-2 text-sm font-semibold rounded transition bg-gold text-black';
    tabOrders.className = 'px-4 py-2 text-sm font-semibold rounded transition text-gray-400 hover:text-gold';
    loadAdminProducts();
  }
}

/* ========== Orders ========== */
async function loadAdminOrders() {
  const container = document.getElementById('admin-orders');
  const status = document.getElementById('order-status-filter')?.value || '';
  const params = new URLSearchParams({ page: String(ordersPage), size: '10' });
  if (status) params.set('status', status);

  container.innerHTML = '<p class="text-gray-500 text-center py-8">Đang tải...</p>';
  try {
    const data = await api('/api/admin/orders?' + params.toString());
    const orders = data.content || [];

    document.getElementById('orders-page-info').textContent =
      `Trang ${data.page + 1}/${Math.max(data.totalPages, 1)} · ${data.totalElements} đơn`;

    const prev = document.getElementById('orders-prev');
    const next = document.getElementById('orders-next');
    if (prev) prev.classList.toggle('hidden', data.page <= 0);
    if (next) next.classList.toggle('hidden', data.page + 1 >= data.totalPages);

    if (orders.length === 0) {
      container.innerHTML = '<p class="text-gray-500 text-center py-8">Không có đơn hàng.</p>';
      return;
    }

    container.innerHTML = orders
      .map(
        (o) => `
      <div class="bg-cardBg border border-gray-800 rounded-lg p-4">
        <div class="flex flex-wrap justify-between gap-2 mb-2">
          <div>
            <span class="font-semibold text-gold">${escapeHtml(o.orderCode || '#' + o.id)}</span>
            <span class="text-xs text-gray-500 ml-2">${formatDate(o.createdAt)}</span>
          </div>
          <span class="text-sm font-serif font-bold">${formatPrice(o.totalAmount)}</span>
        </div>
        <p class="text-xs text-gray-400 mb-3">
          ${escapeHtml(o.recipientName)} · ${escapeHtml(o.recipientPhone)} ·
          ${o.paymentMethod === 'COD' ? 'COD' : 'CK'} · ${paymentStatusLabel(o.paymentStatus)}
        </p>
        <div class="flex flex-wrap gap-2 items-center">
          <select id="status-${o.id}" class="bg-darkBg border border-gray-700 rounded px-2 py-1 text-xs">
            ${['PENDING', 'CONFIRMED', 'SHIPPING', 'DELIVERED', 'CANCELLED']
              .map((s) => `<option value="${s}" ${o.status === s ? 'selected' : ''}>${orderStatusLabel(s)}</option>`)
              .join('')}
          </select>
          <button onclick="updateOrderStatus(${o.id})" class="text-xs bg-gold text-black px-3 py-1 rounded font-semibold hover:bg-gold-light">
            Cập nhật TT
          </button>
          ${
            o.paymentMethod === 'BANK_TRANSFER' && o.paymentStatus === 'UNPAID'
              ? `<button onclick="confirmPayment(${o.id})" class="text-xs border border-green-600 text-green-400 px-3 py-1 rounded hover:bg-green-900/30">
                   Xác nhận đã nhận tiền
                 </button>`
              : ''
          }
        </div>
      </div>`
      )
      .join('');
  } catch (err) {
    container.innerHTML = `<p class="text-red-400 text-center py-8">${escapeHtml(err.message)}</p>`;
  }
}

async function updateOrderStatus(id) {
  const status = document.getElementById(`status-${id}`)?.value;
  if (!status) return;
  try {
    await api(`/api/admin/orders/${id}/status`, {
      method: 'PUT',
      body: JSON.stringify({ status }),
    });
    showToast('Đã cập nhật trạng thái', 'success');
    loadAdminOrders();
  } catch (err) {
    showToast(err.message, 'error');
  }
}

async function confirmPayment(id) {
  try {
    await api(`/api/admin/orders/${id}/payment-status`, {
      method: 'PUT',
      body: JSON.stringify({ paymentStatus: 'PAID' }),
    });
    showToast('Đã xác nhận thanh toán', 'success');
    loadAdminOrders();
  } catch (err) {
    showToast(err.message, 'error');
  }
}

/* ========== Products ========== */
async function loadAdminProducts() {
  const container = document.getElementById('admin-products');
  const keyword = document.getElementById('admin-product-keyword')?.value?.trim() || '';
  const status = document.getElementById('admin-product-status')?.value || '';
  const params = new URLSearchParams({ page: String(productsPage), size: '20' });
  if (keyword) params.set('keyword', keyword);
  if (status) params.set('status', status);

  container.innerHTML = '<p class="text-gray-500 text-center py-8">Đang tải...</p>';
  try {
    const data = await api('/api/admin/products?' + params.toString());
    const products = data.content || [];

    if (products.length === 0) {
      container.innerHTML = '<p class="text-gray-500 text-center py-8">Không có sản phẩm.</p>';
      return;
    }

    container.innerHTML = `
      <table class="w-full text-sm">
        <thead>
          <tr class="text-left text-gray-500 border-b border-gray-800">
            <th class="py-2 pr-2">SKU</th>
            <th class="py-2 pr-2">Tên</th>
            <th class="py-2 pr-2">Giá</th>
            <th class="py-2 pr-2">Kho</th>
            <th class="py-2 pr-2">TT</th>
            <th class="py-2">Thao tác</th>
          </tr>
        </thead>
        <tbody>
          ${products
            .map(
              (p) => `
            <tr class="border-b border-gray-800/60 hover:bg-cardBg/50">
              <td class="py-2.5 pr-2 text-xs text-gray-400">${escapeHtml(p.sku)}</td>
              <td class="py-2.5 pr-2">
                <span class="font-medium">${escapeHtml(p.name)}</span>
                <span class="text-xs text-gray-500 block">${escapeHtml(p.volume || '')} · ${genderLabel(p.gender)}</span>
              </td>
              <td class="py-2.5 pr-2 text-gold">${formatPrice(p.price)}</td>
              <td class="py-2.5 pr-2">${p.stock}</td>
              <td class="py-2.5 pr-2">
                <span class="text-xs ${p.status === 'ACTIVE' ? 'text-green-400' : 'text-red-400'}">${p.status}</span>
              </td>
              <td class="py-2.5 space-x-2 whitespace-nowrap">
                <button onclick='editProduct(${JSON.stringify(p).replace(/'/g, "&#39;")})'
                        class="text-xs text-gold hover:underline">Sửa</button>
                ${
                  p.status === 'ACTIVE'
                    ? `<button onclick="deleteProduct(${p.id})" class="text-xs text-red-400 hover:underline">Ngừng bán</button>`
                    : ''
                }
              </td>
            </tr>`
            )
            .join('')}
        </tbody>
      </table>`;
  } catch (err) {
    container.innerHTML = `<p class="text-red-400 text-center py-8">${escapeHtml(err.message)}</p>`;
  }
}

function openProductForm(product) {
  const modal = document.getElementById('product-modal');
  modal.classList.remove('hidden');
  modal.classList.add('flex');
  document.getElementById('product-modal-title').textContent = product ? 'Sửa sản phẩm' : 'Thêm sản phẩm';

  document.getElementById('pf-id').value = product?.id || '';
  document.getElementById('pf-categoryId').value = product?.categoryId || 1;
  document.getElementById('pf-brandId').value = product?.brandId || 1;
  document.getElementById('pf-sku').value = product?.sku || '';
  document.getElementById('pf-name').value = product?.name || '';
  document.getElementById('pf-price').value = product?.price || '';
  document.getElementById('pf-originalPrice').value = product?.originalPrice || '';
  document.getElementById('pf-gender').value = product?.gender || 'NAM';
  document.getElementById('pf-volume').value = product?.volume || '';
  document.getElementById('pf-stock').value = product?.stock ?? 10;
  document.getElementById('pf-notes').value = product?.fragranceNotes || '';
  document.getElementById('pf-concentration').value = product?.concentration || '';
  document.getElementById('pf-description').value = product?.description || '';
  document.getElementById('pf-images').value = (product?.images || []).join('\n');
  document.getElementById('pf-featured').checked = !!product?.featured;
  document.getElementById('pf-status').value = product?.status || 'ACTIVE';
}

function closeProductForm() {
  const modal = document.getElementById('product-modal');
  modal.classList.add('hidden');
  modal.classList.remove('flex');
}

function editProduct(p) {
  openProductForm(p);
}

async function saveProduct(e) {
  e.preventDefault();
  const id = document.getElementById('pf-id').value;
  const imageText = document.getElementById('pf-images').value.trim();
  const imageUrls = imageText
    ? imageText.split('\n').map((s) => s.trim()).filter(Boolean)
    : [];

  const body = {
    categoryId: Number(document.getElementById('pf-categoryId').value),
    brandId: Number(document.getElementById('pf-brandId').value),
    sku: document.getElementById('pf-sku').value.trim(),
    name: document.getElementById('pf-name').value.trim(),
    price: Number(document.getElementById('pf-price').value),
    originalPrice: document.getElementById('pf-originalPrice').value
      ? Number(document.getElementById('pf-originalPrice').value)
      : null,
    gender: document.getElementById('pf-gender').value,
    volume: document.getElementById('pf-volume').value.trim() || null,
    stock: Number(document.getElementById('pf-stock').value),
    fragranceNotes: document.getElementById('pf-notes').value.trim() || null,
    concentration: document.getElementById('pf-concentration').value.trim() || null,
    description: document.getElementById('pf-description').value.trim() || null,
    featured: document.getElementById('pf-featured').checked,
    status: document.getElementById('pf-status').value,
    imageUrls: imageUrls.length ? imageUrls : null,
  };

  try {
    if (id) {
      await api(`/api/admin/products/${id}`, { method: 'PUT', body: JSON.stringify(body) });
      showToast('Đã cập nhật sản phẩm', 'success');
    } else {
      await api('/api/admin/products', { method: 'POST', body: JSON.stringify(body) });
      showToast('Đã thêm sản phẩm', 'success');
    }
    closeProductForm();
    loadAdminProducts();
  } catch (err) {
    let msg = err.message;
    if (err.data?.errors) msg = Object.values(err.data.errors).join('. ');
    showToast(msg, 'error');
  }
}

async function deleteProduct(id) {
  if (!confirm('Ngừng bán sản phẩm này?')) return;
  try {
    await api(`/api/admin/products/${id}`, { method: 'DELETE' });
    showToast('Đã ngừng bán sản phẩm', 'success');
    loadAdminProducts();
  } catch (err) {
    showToast(err.message, 'error');
  }
}

function formatDate(iso) {
  if (!iso) return '';
  try {
    return new Date(iso).toLocaleString('vi-VN');
  } catch {
    return iso;
  }
}
