const express = require('express');
const { sendErr } = require('./_utils');

/**
 * WORKPLACE: app/routes/module2.js
 * Phân công: xem docs/Phan_cong_GĐ2.md (M2 - Hội viên & Loyalty)
 * DM-01 (KB-01, KT-02): Đăng ký hội viên và mua gói đầu tiên (Thêm)
 * DM-03 (KB-03, KT-04): Ghi điểm thưởng và xét nâng hạng (Cập nhật)
 * DM-04 (KB-04, KT-01 phần cổng): Kiểm tra quyền vào cổng (Tìm kiếm)
 *
 * Trạng thái: các đối tượng CSDL M2 đã cài trong
 * 02_programmability/10_procs_membership.sql, 00_functions.sql, 90_triggers.sql.
 * Các HTTP endpoint demo membership hiện được gọi qua /api/m1 (module1.js);
 * router /api/m2 chỉ phục vụ _info và trả 501 cho đường dẫn chưa gắn demo UI.
 */
module.exports = function module2Routes() {
  const router = express.Router();

  router.get('/_info', (_req, res) => {
    res.json({
      ok: true,
      module: 'M2',
      scope: 'Hội viên & Loyalty',
      kbs: ['KB-01', 'KB-03', 'KB-04'],
      dms: ['DM-01', 'DM-03', 'DM-04'],
      kts: ['KT-01 (phần cổng)', 'KT-02', 'KT-04'],
      workplace: {
        route: 'app/routes/module2.js',
        ui: 'app/public/js/module2.js',
        sql: [
          'scripts/02_programmability/00_functions.sql',
          'scripts/02_programmability/10_procs_membership.sql',
          'scripts/01_schema/02_indexes.sql',
          'scripts/02_programmability/90_triggers.sql',
          'scripts/04_tests/01_smoke_schema.sql',
          'scripts/04_tests/10_test_membership.sql',
          'scripts/04_tests/05_constraint_rb38.sql'
        ]
      },
      implementedObjects: {
        functions: ['fn_CoGoiHieuLuc', 'fn_TraHang_TyLeGiam', 'fn_TienIchChoLoaiGoi', 'fn_SoBuoiPTConLai'],
        procedures: ['usp_DangKy_HV', 'usp_Tao_GoiDaMua', 'usp_Loyalty_GhiDiem', 'usp_Job_HetHanGoi', 'usp_Job_HetHanDiem'],
        triggers: ['trg_HoiVien_CamXoa', 'trg_GoiDaMua_BaoVe', 'trg_LichSuHang_BaoVe', 'trg_LichSuDiem_BaoVe', 'trg_GoiDichVu_KhoaThongSo']
      },
      demoEndpoints: {
        routeFile: 'app/routes/module1.js',
        endpoints: [
          { method: 'POST', path: '/api/m1/dang-ky-hoi-vien', sp: 'usp_DangKy_HV' },
          { method: 'POST', path: '/api/m1/tao-goi-da-mua', sp: 'usp_Tao_GoiDaMua' },
          { method: 'POST', path: '/api/m1/ghi-diem', sp: 'usp_Loyalty_GhiDiem' },
          { method: 'GET',  path: '/api/m1/co-goi-hieu-luc', fn: 'fn_CoGoiHieuLuc' },
          { method: 'GET',  path: '/api/m1/ty-le-giam', fn: 'fn_TraHang_TyLeGiam' },
          { method: 'GET',  path: '/api/m1/tien-ich', fn: 'fn_TienIchChoLoaiGoi' },
          { method: 'GET',  path: '/api/m1/so-buoi-con-lai', fn: 'fn_SoBuoiPTConLai' }
        ]
      },
      note: 'Router /api/m2 chưa có endpoint HTTP riêng (trả 501); các thao tác membership demo đã có ở /api/m1.'
    });
  });

  router.use((_req, res) => {
    sendErr(res, new Error('Endpoint /api/m2 chưa được gắn demo. Xem /api/m2/_info và dùng /api/m1 cho các thao tác membership đã cài.'), 501);
  });
  return router;
};
