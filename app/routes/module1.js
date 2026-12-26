const express = require("express");
const {
  sql,
  getPool,
  sendErr,
  asInt,
  asDateStr,
  asMoney,
} = require("./_utils");

module.exports = function module1Routes({ getBookingTable }) {
  const router = express.Router();
  const bookingTable = () => getBookingTable();

  // DM-09 (KB-08/V5, KT-06): tra cứu CN công tác của NV/HLV tại ngày D
  router.get("/lich-su-cong-tac", async (req, res) => {
    try {
      const maNV = asInt(req.query.maNV, "MaNV");
      const ngay = asDateStr(req.query.ngay, "ngay");
      const pool = await getPool();

      const maCN = await pool
        .request()
        .input("MaNV", sql.Int, maNV)
        .input("NgayD", sql.Date, ngay)
        .query(
          "SELECT dbo.fn_XacDinhChiNhanhTaiNgay(@MaNV, @NgayD) AS MaCNTaiNgay;",
        );

      const ls = await pool.request().input("MaNV", sql.Int, maNV).query(`
          SELECT ls.MaNV, nv.HoTen, ls.MaCN, cn.TenCN, ls.NgayBatDau, ls.NgayKetThuc,
                 CASE WHEN ls.NgayKetThuc IS NULL THEN N'Đang mở' ELSE N'Đã đóng' END AS TinhTrang
          FROM dbo.LichSuCongTac ls
          JOIN dbo.NhanVien nv ON nv.MaNV = ls.MaNV
          JOIN dbo.ChiNhanh cn ON cn.MaCN = ls.MaCN
          WHERE ls.MaNV = @MaNV
          ORDER BY ls.NgayBatDau DESC;
        `);

      res.json({
        ok: true,
        maNV,
        ngay,
        maCNTaiNgay: maCN.recordset[0]?.MaCNTaiNgay ?? null,
        lichSu: ls.recordset,
      });
    } catch (err) {
      sendErr(res, err);
    }
  });

  // DM-10 (KB-08/V5, KT-06): điều chuyển nhân viên
  router.post("/dieu-chuyen", async (req, res) => {
    try {
      const maNV = asInt(req.body.maNV, "MaNV");
      const maCNMoi = asInt(req.body.maCNMoi, "MaCNMoi");
      const ngayHieuLuc = asDateStr(req.body.ngayHieuLuc, "ngayHieuLuc");
      const pool = await getPool();

      await pool
        .request()
        .input("MaNV", sql.Int, maNV)
        .input("MaCNMoi", sql.Int, maCNMoi)
        .input("NgayApDung", sql.Date, ngayHieuLuc)
        .execute("dbo.sp_DieuChuyenNhanVien");

      const after = await pool.request().input("MaNV", sql.Int, maNV)
        .query(`SELECT TOP 5 ls.MaNV, ls.MaCN, ls.NgayBatDau, ls.NgayKetThuc
                FROM dbo.LichSuCongTac ls WHERE ls.MaNV = @MaNV ORDER BY ls.NgayBatDau DESC;`);

      res.json({
        ok: true,
        message: `Đã điều chuyển NV ${maNV} sang CN ${maCNMoi} từ ${ngayHieuLuc}.`,
        lichSuSau: after.recordset,
      });
    } catch (err) {
      sendErr(res, err);
    }
  });

  // Phụ trợ M1/V5 (không thuộc DM-09..13): thêm mức hoa hồng mới (minh họa trigger append-only)
  router.post("/muc-hoa-hong", async (req, res) => {
    try {
      const soTien = asMoney(req.body.soTienMotBuoi, "soTienMotBuoi");
      const ngayApDung = asDateStr(req.body.ngayApDung, "ngayApDung");
      const pool = await getPool();
      await pool
        .request()
        .input("NgayApDung", sql.Date, ngayApDung)
        .input("SoTien", sql.Decimal(18, 0), soTien)
        .query(
          "INSERT INTO dbo.MucHoaHongPT (NgayApDung, SoTien) VALUES (@NgayApDung, @SoTien);",
        );
      res.json({
        ok: true,
        message: `Đã thêm mức hoa hồng ${soTien} áp dụng từ ${ngayApDung}.`,
      });
    } catch (err) {
      sendErr(res, err);
    }
  });

  // Phụ trợ M1/V5: demo UPDATE bị TRG_MucHoaHongPT_AppendOnly chặn
  router.post("/muc-hoa-hong/demo-update", async (req, res) => {
    try {
      const ngayApDung = asDateStr(req.body.ngayApDung, "ngayApDung");
      const soTienMoi = asMoney(req.body.soTienMoi, "soTienMoi");
      const pool = await getPool();
      await pool
        .request()
        .input("NgayApDung", sql.Date, ngayApDung)
        .input("SoTienMoi", sql.Decimal(18, 0), soTienMoi)
        .query(
          "UPDATE dbo.MucHoaHongPT SET SoTien = @SoTienMoi WHERE NgayApDung = @NgayApDung;",
        );
      res.json({
        ok: true,
        message:
          "UPDATE thành công (không mong đợi nếu trigger hoạt động đúng).",
      });
    } catch (err) {
      sendErr(res, err);
    }
  });

  // Phụ trợ M1/V5: demo DELETE bị TRG_MucHoaHongPT_AppendOnly chặn
  router.post("/muc-hoa-hong/demo-delete", async (req, res) => {
    try {
      const ngayApDung = asDateStr(req.body.ngayApDung, "ngayApDung");
      const pool = await getPool();
      await pool
        .request()
        .input("NgayApDung", sql.Date, ngayApDung)
        .query("DELETE FROM dbo.MucHoaHongPT WHERE NgayApDung = @NgayApDung;");
      res.json({
        ok: true,
        message:
          "DELETE thành công (không mong đợi nếu trigger hoạt động đúng).",
      });
    } catch (err) {
      sendErr(res, err);
    }
  });

  // DM-11 (KB-09/V5, KT-06): tính hoa hồng PT theo kỳ
  router.post("/tinh-hoa-hong", async (req, res) => {
    try {
      const thang = asInt(req.body.thang, "thang");
      const nam = asInt(req.body.nam, "nam");
      const pool = await getPool();
      await pool
        .request()
        .input("Thang", sql.TinyInt, thang)
        .input("Nam", sql.SmallInt, nam)
        .execute("dbo.sp_TinhHoaHongPT");
      res.json({ ok: true, message: `Đã tính hoa hồng kỳ ${thang}/${nam}.` });
    } catch (err) {
      sendErr(res, err);
    }
  });

  // DM-13 (KB-09/V5, KT-06): chốt kỳ hoa hồng
  router.post("/chot-ky", async (req, res) => {
    try {
      const thang = asInt(req.body.thang, "thang");
      const nam = asInt(req.body.nam, "nam");
      const pool = await getPool();
      await pool
        .request()
        .input("Thang", sql.TinyInt, thang)
        .input("Nam", sql.SmallInt, nam)
        .execute("dbo.sp_ChotKyHoaHong");
      res.json({ ok: true, message: `Đã chốt kỳ hoa hồng ${thang}/${nam}.` });
    } catch (err) {
      sendErr(res, err);
    }
  });

  // Hỗ trợ xem kết quả hoa hồng kỳ (phục vụ DM-11/12/13, KT-06)
  router.get("/hoa-hong", async (req, res) => {
    try {
      const thang = asInt(req.query.thang, "thang");
      const nam = asInt(req.query.nam, "nam");
      const pool = await getPool();

      const ky = await pool
        .request()
        .input("Thang", sql.TinyInt, thang)
        .input("Nam", sql.SmallInt, nam)
        .query(
          "SELECT Thang, Nam, TrangThai, NgayApDung FROM dbo.KyHoaHong WHERE Thang=@Thang AND Nam=@Nam;",
        );

      const rows = await pool
        .request()
        .input("Thang", sql.TinyInt, thang)
        .input("Nam", sql.SmallInt, nam).query(`
        SELECT hh.MaNV, nv.HoTen, hh.MaCN, cn.TenCN, hh.Thang, hh.Nam, hh.SoBuoi,
               m.SoTien AS SoTienMotBuoi,
               CAST(hh.SoBuoi AS DECIMAL(18,0)) * m.SoTien AS TongHoaHong
        FROM dbo.HoaHongPT hh
        JOIN dbo.HLV hlv ON hlv.MaNV = hh.MaNV
        JOIN dbo.NhanVien nv ON nv.MaNV = hlv.MaNV
        JOIN dbo.ChiNhanh cn ON cn.MaCN = hh.MaCN
        JOIN dbo.KyHoaHong ky ON ky.Thang = hh.Thang AND ky.Nam = hh.Nam
        JOIN dbo.MucHoaHongPT m ON m.NgayApDung = ky.NgayApDung
        WHERE hh.Thang = @Thang AND hh.Nam = @Nam
        ORDER BY hh.MaNV, hh.MaCN;`);

      const summary = await pool
        .request()
        .input("Thang", sql.TinyInt, thang)
        .input("Nam", sql.SmallInt, nam).query(`
        SELECT COUNT(*) AS SoDong,
               COALESCE(SUM(hh.SoBuoi), 0) AS TongSoBuoi,
               COALESCE(SUM(CAST(hh.SoBuoi AS DECIMAL(18,0)) * m.SoTien), 0) AS TongTien
        FROM dbo.HoaHongPT hh
        JOIN dbo.KyHoaHong ky ON ky.Thang = hh.Thang AND ky.Nam = hh.Nam
        JOIN dbo.MucHoaHongPT m ON m.NgayApDung = ky.NgayApDung
        WHERE hh.Thang = @Thang AND hh.Nam = @Nam;`);

      res.json({
        ok: true,
        ky: ky.recordset[0] || null,
        summary: summary.recordset[0],
        rows: rows.recordset,
      });
    } catch (err) {
      sendErr(res, err);
    }
  });

  // DM-12 (KB-09/V5, KT-06): xóa kết quả hoa hồng kỳ chưa chốt
  router.delete("/hoa-hong", async (req, res) => {
    try {
      const thang = asInt(req.query.thang ?? req.body?.thang, "thang");
      const nam = asInt(req.query.nam ?? req.body?.nam, "nam");
      const pool = await getPool();
      const r = await pool
        .request()
        .input("Thang", sql.TinyInt, thang)
        .input("Nam", sql.SmallInt, nam)
        .query(
          "DELETE FROM dbo.HoaHongPT WHERE Thang=@Thang AND Nam=@Nam; SELECT @@ROWCOUNT AS deletedCount;",
        );
      const deleted =
        r.recordsets?.[1]?.[0]?.deletedCount ??
        r.recordset?.[0]?.deletedCount ??
        0;
      res.json({
        ok: true,
        message: `Đã xóa ${deleted} dòng HoaHongPT của kỳ ${thang}/${nam}.`,
        deletedCount: deleted,
      });
    } catch (err) {
      sendErr(res, err);
    }
  });

  // KT-06 (hỗ trợ KB-08/09, liên quan DM-09/DM-11; không phải DM riêng): đối soát CN tại ngày dạy
  function buildKT06Query(mode) {
    const bt = bookingTable();
    const groupExpr =
      mode === "baseline"
        ? "lh.MaCN"
        : "dbo.fn_XacDinhChiNhanhTaiNgay(lh.MaHLV, CAST(lh.ThoiGianBatDau AS DATE))";
    return `
      SELECT lh.MaHLV,
             ${groupExpr} AS MaCN,
             COUNT(*) AS SoBuoi
      FROM dbo.${bt} AS lh
      WHERE lh.TrangThai = N'Đã hoàn thành'
        AND lh.ThoiGianBatDau >= @Tu
        AND lh.ThoiGianBatDau <  @Den
      GROUP BY lh.MaHLV, ${groupExpr}
      ORDER BY lh.MaHLV, MaCN;`;
  }

  router.get("/kt06/baseline", async (req, res) => {
    try {
      const tu = asDateStr(req.query.tu || "2026-06-01", "tu");
      const den = asDateStr(req.query.den || "2026-07-01", "den");
      const pool = await getPool();
      const r = await pool
        .request()
        .input("Tu", sql.Date, tu)
        .input("Den", sql.Date, den)
        .query(buildKT06Query("baseline"));
      res.json({
        ok: true,
        mode: "baseline",
        tu,
        den,
        bookingTable: bookingTable(),
        rowCount: r.recordset.length,
        rows: r.recordset,
      });
    } catch (err) {
      sendErr(res, err);
    }
  });

  router.get("/kt06/optimized", async (req, res) => {
    try {
      const tu = asDateStr(req.query.tu || "2026-06-01", "tu");
      const den = asDateStr(req.query.den || "2026-07-01", "den");
      const pool = await getPool();
      const r = await pool
        .request()
        .input("Tu", sql.Date, tu)
        .input("Den", sql.Date, den)
        .query(buildKT06Query("optimized"));
      res.json({
        ok: true,
        mode: "optimized",
        tu,
        den,
        bookingTable: bookingTable(),
        rowCount: r.recordset.length,
        rows: r.recordset,
      });
    } catch (err) {
      sendErr(res, err);
    }
  });

  router.get("/kt06/compare", async (req, res) => {
    try {
      const tu = asDateStr(req.query.tu || "2026-06-01", "tu");
      const den = asDateStr(req.query.den || "2026-07-01", "den");
      const thang = asInt(req.query.thang || "6", "thang");
      const nam = asInt(req.query.nam || "2026", "nam");
      const pool = await getPool();

      const [baseline, optimized, hoahong] = await Promise.all([
        pool
          .request()
          .input("Tu", sql.Date, tu)
          .input("Den", sql.Date, den)
          .query(buildKT06Query("baseline")),
        pool
          .request()
          .input("Tu", sql.Date, tu)
          .input("Den", sql.Date, den)
          .query(buildKT06Query("optimized")),
        pool
          .request()
          .input("Thang", sql.TinyInt, thang)
          .input("Nam", sql.SmallInt, nam)
          .query(
            "SELECT MaNV AS MaHLV, MaCN, SoBuoi FROM dbo.HoaHongPT WHERE Thang=@Thang AND Nam=@Nam ORDER BY MaNV, MaCN;",
          ),
      ]);

      const key = (r) => `${r.MaHLV}|${r.MaCN}|${r.SoBuoi}`;
      const baseKeys = new Set(baseline.recordset.map(key));
      const optKeys = new Set(optimized.recordset.map(key));
      const hhKeys = new Set(hoahong.recordset.map(key));
      const diff = (a, b) => ({
        onlyInA: [...a].filter((x) => !b.has(x)),
        onlyInB: [...b].filter((x) => !a.has(x)),
      });
      const baseVsOpt = diff(baseKeys, optKeys);
      const optVsHH = diff(optKeys, hhKeys);

      res.json({
        ok: true,
        tu,
        den,
        thang,
        nam,
        bookingTable: bookingTable(),
        baseline: {
          rowCount: baseline.recordset.length,
          rows: baseline.recordset,
        },
        optimized: {
          rowCount: optimized.recordset.length,
          rows: optimized.recordset,
        },
        hoaHong: {
          rowCount: hoahong.recordset.length,
          rows: hoahong.recordset,
        },
        compare: {
          baselineVsOptimized: baseVsOpt,
          optimizedVsHoaHong: optVsHH,
          soDongLech: optVsHH.onlyInA.length + optVsHH.onlyInB.length,
          hlv1: {
            baseline: baseline.recordset.filter((r) => Number(r.MaHLV) === 1),
            optimized: optimized.recordset.filter((r) => Number(r.MaHLV) === 1),
          },
        },
        measured: {
          note: "Số liệu đo lấy từ log KT-06 (3+3 lần, warm cache, không DBCC DROPCLEANBUFFERS).",
          baseline: {
            logicalReads: [590, 590, 590],
            cpuMs: [8, 10, 7],
            elapsedMs: [8, 10, 7],
            rows: 48,
          },
          optimized: {
            logicalReads: [17, 17, 17],
            cpuMs: [143, 127, 148],
            elapsedMs: [150, 132, 155],
            rows: 48,
          },
        },
      });
    } catch (err) {
      sendErr(res, err);
    }
  });

  return router;
};
