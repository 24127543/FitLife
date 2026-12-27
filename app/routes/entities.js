
const express = require('express');
const { sql, getPool, sendErr, asInt } = require('./_utils');

const ENTITIES = {
  'hoi-vien': {
    title: 'Hội viên',
    table: 'dbo.HoiVien',
    key: 'MaHV',
    defaultOrder: 'MaHV DESC',
    columns: [
      { key: 'MaHV', label: 'Mã hội viên' },
      { key: 'HoTenHV', label: 'Họ tên' },
      { key: 'GioiTinh', label: 'Giới tính' },
      { key: 'NgaySinh', label: 'Ngày sinh', type: 'date' },
      { key: 'SDTHV', label: 'Số điện thoại' },
      { key: 'Email', label: 'Email' },
      { key: 'NgayDangKy', label: 'Ngày đăng ký', type: 'date' },
      { key: 'DiemTichLuy', label: 'Điểm tích lũy' },
    ],
    search: ['HoTenHV', 'SDTHV', 'Email', 'CCCD']
  },
  'goi-dich-vu': {
    title: 'Gói dịch vụ',
    table: 'dbo.GoiDichVu',
    key: 'MaGoi',
    defaultOrder: 'MaGoi ASC',
    columns: [
      { key: 'MaGoi', label: 'Mã gói' },
      { key: 'TenGoi', label: 'Tên gói' },
      { key: 'LoaiGoi', label: 'Loại gói' },
      { key: 'ThoiHan', label: 'Thời hạn (tháng)' },
      { key: 'SoBuoiPT', label: 'Số buổi huấn luyện' },
      { key: 'GiaBan', label: 'Giá bán', type: 'money' },
    ],
    search: ['TenGoi', 'LoaiGoi']
  },
  'hoa-don': {
    title: 'Hóa đơn',
    table: 'dbo.HoaDon',
    key: 'MaHD',
    defaultOrder: 'MaHD DESC',
    columns: [
      { key: 'MaHD', label: 'Mã hóa đơn' },
      { key: 'NgayLap', label: 'Ngày lập', type: 'datetime' },
      { key: 'MaNVLap', label: 'Nhân viên lập' },
      { key: 'MaHV', label: 'Mã hội viên' },
      { key: 'MaCN', label: 'Mã chi nhánh' },
      { key: 'GiamGia', label: 'Giảm giá', type: 'money' },
      { key: 'HinhThucThanhToan', label: 'Thanh toán' },
    ],
    search: ['HinhThucThanhToan']
  },
  'chi-nhanh': {
    title: 'Chi nhánh',
    table: 'dbo.ChiNhanh',
    key: 'MaCN',
    defaultOrder: 'MaCN ASC',
    columns: [
      { key: 'MaCN', label: 'Mã chi nhánh' },
      { key: 'TenCN', label: 'Tên chi nhánh' },
      { key: 'TrangThai', label: 'Trạng thái' },
    ],
    search: ['TenCN', 'TrangThai']
  },
  'nhan-vien': {
    title: 'Nhân viên',
    table: 'dbo.NhanVien',
    key: 'MaNV',
    defaultOrder: 'MaNV ASC',
    columns: [
      { key: 'MaNV', label: 'Mã nhân viên' },
      { key: 'HoTen', label: 'Họ tên' },
    ],
    search: ['HoTen']
  },
  'lich-cong-tac': {
    title: 'Lịch công tác',
    table: 'dbo.LichSuCongTac',
    key: 'MaNV',
    defaultOrder: 'NgayBatDau DESC, MaNV ASC',
    columns: [
      { key: 'MaNV', label: 'Mã nhân viên' },
      { key: 'HoTen', label: 'Họ tên' },
      { key: 'MaCN', label: 'Mã chi nhánh' },
      { key: 'TenCN', label: 'Chi nhánh' },
      { key: 'NgayBatDau', label: 'Ngày bắt đầu', type: 'date' },
      { key: 'NgayKetThuc', label: 'Ngày kết thúc', type: 'date' },
      { key: 'TinhTrang', label: 'Tình trạng' },
    ],
    search: ['HoTen', 'TenCN'],
    query: `
      SELECT ls.MaNV, nv.HoTen, ls.MaCN, cn.TenCN, ls.NgayBatDau, ls.NgayKetThuc,
             CASE WHEN ls.NgayKetThuc IS NULL THEN N'Đang làm việc' ELSE N'Đã kết thúc' END AS TinhTrang
      FROM dbo.LichSuCongTac ls
      JOIN dbo.NhanVien nv ON nv.MaNV = ls.MaNV
      JOIN dbo.ChiNhanh cn ON cn.MaCN = ls.MaCN
    `,
    countQuery: `SELECT COUNT(*) AS total FROM dbo.LichSuCongTac ls JOIN dbo.NhanVien nv ON nv.MaNV=ls.MaNV JOIN dbo.ChiNhanh cn ON cn.MaCN=ls.MaCN`
  },
  'hoa-hong': {
    title: 'Hoa hồng huấn luyện viên',
    table: 'dbo.HoaHongPT',
    key: 'MaHLV',
    defaultOrder: 'Nam DESC, Thang DESC, MaHLV ASC, MaCN ASC',
    columns: [
      { key: 'Thang', label: 'Tháng' },
      { key: 'Nam', label: 'Năm' },
      { key: 'MaHLV', label: 'Mã huấn luyện viên' },
      { key: 'HoTen', label: 'Họ tên' },
      { key: 'MaCN', label: 'Mã chi nhánh' },
      { key: 'TenCN', label: 'Chi nhánh' },
      { key: 'SoBuoi', label: 'Số buổi hoàn thành' },
      { key: 'MucHoaHongApDung', label: 'Mức hoa hồng áp dụng', type: 'money' },
      { key: 'TongHoaHong', label: 'Tổng tiền hoa hồng', type: 'money' },
      { key: 'TrangThaiKy', label: 'Tình trạng tháng' },
    ],
    search: ['HoTen', 'TenCN', 'TrangThaiKy'],
    query: `
      SELECT hh.Thang, hh.Nam, hh.MaNV AS MaHLV, nv.HoTen, hh.MaCN, cn.TenCN,
             hh.SoBuoi, ky.NgayApDung, m.SoTien AS MucHoaHongApDung,
             CAST(hh.SoBuoi AS DECIMAL(18,0)) * m.SoTien AS TongHoaHong,
             ky.TrangThai AS TrangThaiKy
      FROM dbo.HoaHongPT hh
      JOIN dbo.NhanVien nv ON nv.MaNV = hh.MaNV
      JOIN dbo.ChiNhanh cn ON cn.MaCN = hh.MaCN
      JOIN dbo.KyHoaHong ky ON ky.Thang = hh.Thang AND ky.Nam = hh.Nam
      JOIN dbo.MucHoaHongPT m ON m.NgayApDung = ky.NgayApDung
    `,
    countQuery: `SELECT COUNT(*) AS total FROM dbo.HoaHongPT hh JOIN dbo.NhanVien nv ON nv.MaNV=hh.MaNV JOIN dbo.ChiNhanh cn ON cn.MaCN=hh.MaCN JOIN dbo.KyHoaHong ky ON ky.Thang=hh.Thang AND ky.Nam=hh.Nam JOIN dbo.MucHoaHongPT m ON m.NgayApDung=ky.NgayApDung`
  },
  'ky-hoa-hong': {
    title: 'Kỳ hoa hồng',
    table: 'dbo.KyHoaHong',
    key: 'Thang',
    defaultOrder: 'Nam DESC, Thang DESC',
    columns: [
      { key: 'Thang', label: 'Tháng' },
      { key: 'Nam', label: 'Năm' },
      { key: 'NgayApDung', label: 'Ngày áp dụng mức hoa hồng', type: 'date' },
      { key: 'TrangThai', label: 'Trạng thái' },
    ],
    search: ['TrangThai']
  }
};

function safeEntity(id) {
  const e = ENTITIES[id];
  if (!e) throw new Error('Thực thể không hợp lệ.');
  return e;
}

module.exports = function entityRoutes() {
  const router = express.Router();

  router.get('/', (_req, res) => {
    res.json({ ok: true, entities: Object.entries(ENTITIES).map(([id, e]) => ({ id, title: e.title })) });
  });

  router.get('/:id', async (req, res) => {
    try {
      const id = req.params.id;
      const e = safeEntity(id);
      const page = Math.max(1, asInt(req.query.page || 1, 'page'));
      const pageSize = Math.min(100, Math.max(1, asInt(req.query.pageSize || 20, 'pageSize')));
      const q = typeof req.query.q === 'string' ? req.query.q.trim() : '';
      const offset = (page - 1) * pageSize;
      const pool = await getPool();
      const request = pool.request();
      request.input('offset', sql.Int, offset);
      request.input('limit', sql.Int, pageSize);

      const whereParts = [];
      if (q && e.search && e.search.length) {
        request.input('q', sql.NVarChar(200), `%${q}%`);
        const cols = e.search.map(c => `${c} LIKE @q`);
        whereParts.push(`(${cols.join(' OR ')})`);
      }
      const where = whereParts.length ? ` WHERE ${whereParts.join(' AND ')}` : '';
      const base = e.query ? `FROM (${e.query}) AS t` : `FROM ${e.table}`;
      const countBase = e.countQuery ? `FROM (${e.countQuery.replace(/^SELECT COUNT\(\*\) AS total\s+/i,'SELECT 1 ')}) AS t` : (e.query ? `FROM (${e.query}) AS t` : `FROM ${e.table}`);
      // simpler count: wrap base
      const countSql = `SELECT COUNT(*) AS total ${base}${where};`;
      const dataSql = `SELECT * ${base}${where} ORDER BY ${e.defaultOrder} OFFSET @offset ROWS FETCH NEXT @limit ROWS ONLY;`;

      const [countRs, dataRs] = await Promise.all([
        request.query(countSql),
        pool.request().input('offset', sql.Int, offset).input('limit', sql.Int, pageSize).input('q', sql.NVarChar(200), `%${q}%`).query(dataSql)
      ]);
      const total = countRs.recordset[0]?.total || 0;
      res.json({
        ok: true,
        entity: { id, title: e.title, key: e.key, columns: e.columns, defaultOrder: e.defaultOrder },
        page, pageSize, total, q,
        rows: dataRs.recordset,
      });
    } catch (err) { sendErr(res, err); }
  });

  return router;
};
