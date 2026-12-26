const express = require('express');
const { sql, getPool, sendErr, asInt, asDateStr, asMoney } = require('./_utils');

/**
 * WORKPLACE: app/routes/module2.js
 * Phân công: xem docs/Phan_cong_GĐ2.md (M2 - Hội viên & Loyalty)
 * DM-01 (KB-01, KT-02): Đăng ký hội viên và mua gói đầu tiên (Thêm)
 * DM-03 (KB-03, KT-04): Ghi điểm thưởng và xét nâng hạng (Cập nhật)
 * DM-04 (KB-04, KT-01 phần cổng): Kiểm tra quyền vào cổng (Tìm kiếm)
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
          'scripts/02_programmability/10_procs_membership.sql',
          'scripts/01_schema/02_indexes.sql',
          'scripts/02_programmability/90_triggers.sql',
          'scripts/04_tests/10_test_membership.sql'
        ]
      },
      endpoints: [
        { method: 'POST', path: '/api/m2/dang-ky-mua-goi', dm: 'DM-01', sp: 'sp_DangKyHoiVien_MuaGoi' },
        { method: 'POST', path: '/api/m2/ghi-diem-xet-hang', dm: 'DM-03', sp: 'sp_GhiDiem_XetHang' },
        { method: 'GET',  path: '/api/m2/kiem-tra-quyen-vao-cong', dm: 'DM-04', sp: 'sp_KiemTraQuyenVaoCong' }
      ]
    });
  });

  // TODO DM-01: POST /dang-ky-mua-goi -> EXEC dbo.sp_DangKyHoiVien_MuaGoi
  // TODO DM-03: POST /ghi-diem-xet-hang -> EXEC dbo.sp_GhiDiem_XetHang
  // TODO DM-04: GET  /kiem-tra-quyen-vao-cong?maHV=&maCN=&thoiGian= -> EXEC dbo.sp_KiemTraQuyenVaoCong

  router.use((_req, res) => {
    sendErr(res, new Error('M2 (Hội viên & Loyalty) chưa được cài đặt. Xem /api/m2/_info và docs/Phan_cong_GĐ2.md.'), 501);
  });
  return router;
};
