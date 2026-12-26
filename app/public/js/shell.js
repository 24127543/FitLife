import { api, esc } from './common.js';
import { initModule1 } from './module1.js';
import { initModule2 } from './module2.js';
import { initModule3 } from './module3.js';
import { initModule4 } from './module4.js';
import { initEntities, loadEntity } from './entities.js';

const ENTITY_NAV = [
  { id: 'hoi-vien', label: 'Hội viên' },
  { id: 'goi-dich-vu', label: 'Gói dịch vụ' },
  { id: 'hoa-don', label: 'Hóa đơn' },
  { id: 'chi-nhanh', label: 'Chi nhánh' },
  { id: 'nhan-vien', label: 'Nhân viên' },
  { id: 'lich-cong-tac', label: 'Nơi làm việc' },
  { id: 'hoa-hong', label: 'Hoa hồng huấn luyện viên' },
];

function parseRoute() {
  const hash = (location.hash || '#/trang-chu').replace(/^#/, '');
  const parts = hash.split('/').filter(Boolean);
  if (parts[0] === 'thuc-the' && parts[1]) return { view: 'entity', id: parts[1] };
  if (parts[0] === 'tab' && parts[1]) return { view: 'home', tab: parts[1] };
  return { view: 'home', tab: parts[1] || 'tra-cuu' };
}

function setActiveNav(route) {
  document.querySelectorAll('[data-nav]').forEach(a => {
    const nav = a.dataset.nav;
    const active = (route.view === 'home' && nav === 'home') || (route.view === 'entity' && nav === route.id);
    a.classList.toggle('active', active);
  });
}

function showHome(tab) {
  document.getElementById('view-home').classList.remove('hidden');
  document.getElementById('view-entity').classList.add('hidden');
  window.dispatchEvent(new CustomEvent('fitlife:home', { detail: { tab } }));
  document.getElementById('pageTitle').textContent = 'Trang chủ';
  document.getElementById('pageDesc').textContent = 'Quản lý các hoạt động hằng ngày của phòng tập.';
}

function showEntity(id) {
  document.getElementById('view-home').classList.add('hidden');
  document.getElementById('view-entity').classList.remove('hidden');
  const item = ENTITY_NAV.find(x => x.id === id);
  const title = item ? item.label : 'Dữ liệu';
  document.getElementById('entityTitle').textContent = title;
  document.getElementById('entityTitleH1').textContent = title;
  document.getElementById('entityDesc').textContent = 'Thông tin hiện có trong hệ thống.';
  loadEntity(id, { page: 1, resetSearch: true });
}

function applyRoute() {
  const route = parseRoute();
  setActiveNav(route);
  if (route.view === 'entity') showEntity(route.id);
  else showHome(route.tab);
}

async function loadHealth() {
  const dot = document.getElementById('dbDot');
  const text = document.getElementById('dbText');
  const meta = document.getElementById('dbMeta');
  try {
    const data = await api('/api/health');
    dot.className = 'dot ok';
    text.textContent = 'Đã kết nối dữ liệu';
    meta.textContent = `Cập nhật lúc ${new Date(data.db.serverTime).toLocaleString('vi-VN')}`;
  } catch {
    dot.className = 'dot err';
    text.textContent = 'Chưa kết nối được';
    meta.textContent = 'Thử tải lại hoặc báo người hỗ trợ.';
  }
}

function wire() {
  document.querySelectorAll('[data-nav]').forEach(a => {
    a.addEventListener('click', (e) => {
      e.preventDefault();
      const nav = a.dataset.nav;
      if (nav === 'home') location.hash = '#/trang-chu';
      else location.hash = `#/thuc-the/${nav}`;
    });
  });
  document.getElementById('btnRefresh').addEventListener('click', () => {
    loadHealth();
    window.dispatchEvent(new CustomEvent('fitlife:refresh'));
    applyRoute();
  });
  window.addEventListener('hashchange', applyRoute);
  window.addEventListener('fitlife:refresh', loadHealth);
}

wire();
loadHealth();
initModule1();
initModule2();
initModule3();
initModule4();
initEntities();
applyRoute();
