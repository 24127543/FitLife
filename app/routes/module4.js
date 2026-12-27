const express = require('express');
const { sendErr } = require('./_utils');

/**
 * WORKPLACE: app/routes/module4.js
 * Phân công: xem docs/Phan_cong_GĐ2.md (M4 - Hóa đơn & Báo cáo)
 * DM-02 (KB-02, KT-03): Lập hóa đơn bán lẻ/mua gói (Thêm)
 * DM-14 (KB-10, KT-03): Báo cáo doanh thu theo chi nhánh/kỳ (Thống kê)
 * DM-15 (KB-10, KT-03): Báo cáo tỷ lệ lấp đầy theo khung giờ (Thống kê)
 *
 * Trạng thái: usp_ThanhToan_HoaDon đã cài trong 20_procs_sales.sql.
 * sp_BaoCaoDoanhThu / sp_BaoCaoTyLeLapDay mới là đề xuất trong báo cáo;
 * router /api/m4 chưa gắn HTTP endpoint demo (trả 501).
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
          'scripts/04_tests/01_smoke_schema.sql',
          'scripts/04_tests/20_test_sales.sql'
        ]
      },
      implementedObjects: {
        procedures: ['usp_ThanhToan_HoaDon'],
        indexes: ['IX_HoaDon_MaCN_NgayLap', 'IX_ChiTietHoaDonSP_MaSP']
      },
      proposedObjects: ['sp_BaoCaoDoanhThu', 'sp_BaoCaoTyLeLapDay'],
      note: 'Chưa có HTTP endpoint demo cho M4; hai báo cáo DM-14/DM-15 chưa được cài đặt.'
    });
  });

  router.use((_req, res) => {
    sendErr(res, new Error('M4 (Hóa đơn & Báo cáo) chưa được gắn HTTP endpoint demo. Xem /api/m4/_info và docs/Phan_cong_GĐ2.md.'), 501);
  });
  return router;
};
