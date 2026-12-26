import { showMsg } from './common.js';

/**
 * WORKPLACE: app/public/js/module4.js
 * Phân công: docs/Phan_cong_GĐ2.md (M4 - Hóa đơn & Báo cáo)
 * DM-02 (KB-02, KT-03): Lập hóa đơn bán lẻ/mua gói (Thêm)                   -> POST /api/m4/lap-hoa-don
 * DM-14 (KB-10, KT-03): Báo cáo doanh thu theo chi nhánh/kỳ (Thống kê)      -> GET  /api/m4/bao-cao-doanh-thu
 * DM-15 (KB-10, KT-03): Báo cáo tỷ lệ lấp đầy theo khung giờ (Thống kê)     -> GET  /api/m4/bao-cao-ty-le-lap-day
 * SQL gợi ý: scripts/02_programmability/20_procs_sales.sql, scripts/04_tests/20_test_sales.sql
 */
export function initModule4() {
  function showInfo(panelId) {
    const el = document.getElementById(panelId);
    if (!el) return;
    showMsg(el, 'Chức năng này đang được hoàn thiện.', 'info');
  }

  document.getElementById('btnM4InfoDm02')?.addEventListener('click', () => showInfo('m4Dm02Result'));
  document.getElementById('btnM4InfoDm14')?.addEventListener('click', () => showInfo('m4Dm14Result'));
  document.getElementById('btnM4InfoDm15')?.addEventListener('click', () => showInfo('m4Dm15Result'));

  // TODO DM-02: submit form -> POST /api/m4/lap-hoa-don
  // TODO DM-14: submit form -> GET  /api/m4/bao-cao-doanh-thu
  // TODO DM-15: submit form -> GET  /api/m4/bao-cao-ty-le-lap-day
}
