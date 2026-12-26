const express = require('express');
const { sql, getPool, sendErr, asInt, asDateStr, asMoney } = require('./_utils');

/**
 * WORKPLACE: app/routes/module4.js
 * Phân công: xem docs/Phan_cong_GĐ2.md (M4 - Hóa đơn & Báo cáo)
 * DM-02 (KB-02, KT-03): Lập hóa đơn bán lẻ/mua gói (Thêm)
 * DM-14 (KB-10, KT-03): Báo cáo doanh thu theo chi nhánh/kỳ (Thống kê)
 * DM-15 (KB-10, KT-03): Báo cáo tỷ lệ lấp đầy theo khung giờ (Thống kê)
 */
module.exports = function module4Routes() {
  const router = express.Router();

  router.get('/_info', (_req, res) => {
    res.json({
      ok: true,
      module: 'M4',
      scope: 'Hóa đơn & Báo cáo',
      kbs: ['KB-02', 'KB-10'],
      dms: ['DM-02', 'DM-14', 'DM-15'],
      kts: ['KT-03'],
      workplace: {
        route: 'app/routes/module4.js',
        ui: 'app/public/js/module4.js',
        sql: [
          'scripts/02_programmability/20_procs_sales.sql',
          'scripts/01_schema/02_indexes.sql',
          'scripts/04_tests/20_test_sales.sql'
        ]
      },
      endpoints: [
        { method: 'POST', path: '/api/m4/lap-hoa-don', dm: 'DM-02', sp: 'sp_LapHoaDon' },
        { method: 'GET',  path: '/api/m4/bao-cao-doanh-thu', dm: 'DM-14', sp: 'sp_BaoCaoDoanhThu' },
        { method: 'GET',  path: '/api/m4/bao-cao-ty-le-lap-day', dm: 'DM-15', sp: 'sp_BaoCaoTyLeLapDay' }
      ]
    });
  });

  // TODO DM-02: POST /lap-hoa-don -> EXEC dbo.sp_LapHoaDon
  // TODO DM-14: GET  /bao-cao-doanh-thu?tu=&den=&maCN= -> EXEC dbo.sp_BaoCaoDoanhThu
  // TODO DM-15: GET  /bao-cao-ty-le-lap-day?tu=&den=&maCN= -> EXEC dbo.sp_BaoCaoTyLeLapDay

  router.use((_req, res) => {
    sendErr(res, new Error('M4 (Hóa đơn & Báo cáo) chưa được cài đặt. Xem /api/m4/_info và docs/Phan_cong_GĐ2.md.'), 501);
  });
  return router;
};
