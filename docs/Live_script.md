# Kịch bản demo trực tiếp

> Tài liệu nội bộ của nhóm (thư mục `docs/` sẽ bị xoá trước khi nộp). Giải thích chi tiết: [Explanation.md](Explanation.md) · Câu hỏi ôn: [Question.md](Question.md).

Gợi ý chia bước theo bảng **Team assignment** trong README: A (Võ Minh Trí) bước 1, 2, 5, 10–14 · B (Lê Minh Nhật) bước 3, 4, 6, 6b ·
C (Nguyễn Trọng Nhân) bước 7–9, 20, 23 · D (Dương Minh Nhật) bước 15–18 · E (Trần Thế Nhân) bước 19, 21, 22. Điền cột **Người nói** sau khi chốt. Mọi bước đều chạy đúng trên DB **vừa reset**, theo đúng thứ tự.

## 0. Chuẩn bị (trước khi thầy vào)

- Máy demo: ______________ · Máy dự phòng: ______________
- Reset DB (trong `A2/`): `./sql/reset_demo.sh` (đọc `.env`, chạy offline được)
- Tự kiểm tra (tuỳ chọn): `./tests/run_all.sh` (phải toàn PASS; script tự reset lại DB)
- Chạy app: `source venv/bin/activate && cd app && python run.py` → mở http://127.0.0.1:5000
- Mở sẵn MySQL Workbench trên `ahamove_a2` để trả lời câu hỏi kiểu "cho xem dữ liệu".
- Chân mỗi trang liệt kê mọi câu `CALL …` / `SELECT fn(…)` đã gửi tới MySQL. Nhớ chỉ vào đó.

## 1. Tài khoản

Đăng nhập bằng số điện thoại. Tài khoản đang đăng nhập là người thực hiện mọi lời gọi procedure.

| Vai trò | SĐT | Ghi chú |
|---|---|---|
| Khách #1 | `0901000001` | ví nhiều tiền |
| Khách #2 | `0901000002` | ví 30.000 ₫ (lỗi C3) |
| Tài xế #6 | `0902000006` | đủ điều kiện nhận đơn |
| Tài xế #7 / #8 / #9 | `0902000007` / `08` / `09` | đang giữ đơn 103 / chưa xác minh / bảo hiểm hết hạn |
| Nhân viên #11 | `0903000011` | có quyền huỷ + xoá |
| Nhân viên #12 | `0903000012` | không có quyền huỷ (lỗi C12) |

## 2. Các bước

| # | Người nói | Đăng nhập | Màn hình | Thao tác | Đối tượng | Kết quả mong đợi |
|---|---|---|---|---|---|---|
| 1 | | Khách #1 | New order (§3.1) | SGN Bike, BALANCE, 5 kg, mã AHA50. Lấy hàng "268 Ly Thuong Kiet, District 10"; giao "45 Nguyen Hue, District 1" (COD 150.000) và "86 Cao Thang, District 3" (nút + Add drop-off) | `sp_Order_Create`, `fn_EstimateRouteKm` | Đơn #110 ASSIGNING, ước tính 9,5 km, tổng 65.500 ₫; sổ giao dịch có PAYMENT −65.500 |
| 2 | | Khách #1 | New order | Lần lượt: mã EXP2025 / SĐT điểm giao "123" / COD 2.500.000 | `sp_Order_Create` | `[C13_Promo]` / `[C1_Route]` / `[C2_COD]`; form giữ nguyên dữ liệu đã nhập |
| 3 | | Khách #1 | Chi tiết #110 | Edit details: LOADING = 2 → Save | UpdateDetails → trigger `ORDER_REQUEST` (§2.2.2) B → A | Phí yêu cầu 30.000; tổng 95.500; PAYMENT −95.500; ví giảm thêm 30.000 |
| 4 | | Khách #1 | Chi tiết #110 | Edit details: Express = 2 → Save | Kiểm tra C5 trong cùng trigger | `[C5_Request] EXPRESS is a yes/no request…` |
| 5 | | Khách #1 | Chi tiết #110 | Edit details: mã PCT10 | `sp_Order_UpdateDetails` | Giảm 10.050; tổng 90.450; PAYMENT cập nhật theo |
| 6 | | Khách #2 | New order | BALANCE, lấy "268 Ly Thuong Kiet, District 10", giao "1 Vo Van Ngan, Thu Duc" | `sp_Order_Create` | `[C3_Wallet] Customer #2 can spend 30,000 VND but the order costs 113,500 VND…` |
| 6b | | Khách #2 | My account | Nạp 500 (lỗi), rồi 100.000; làm lại bước 6 | `sp_Wallet_TopUp` → trigger `TRANSACTION` (§2.2.2 A) | `[TopUp_Input]`; sau đó ví 130.000 và tạo đơn thành công |
| 7 | | Tài xế #9 | My account → Orders | Đọc cảnh báo, rồi Orders → dòng 110 → Accept | Trigger C8 (§2.2.1) | Hồ sơ: INSURANCE EXPIRED; Accept → `[C8_Eligibility] … expired on 2026-11-03` |
| 8 | | Tài xế #8, #7 | Orders | Dòng 110 → Accept | Trigger C8 | "not verified" / "already has active order #103" |
| 9 | | Tài xế #6 | My account → Orders | Go OFFLINE → Accept đơn 110 → Go ONLINE | `sp_Driver_SetWorkStatus` + C8 | `[C8_Eligibility] … must be ONLINE to accept` |
| 10 | | Tài xế #6 | Chi tiết #110 | Accept, rồi Start trip | `sp_Order_UpdateLifecycle` | ACCEPTED → IN_PROCESS |
| 11 | | Khách #1 | My orders | Dòng 110 → Cancel | `sp_Order_UpdateLifecycle` | `[C7_Cancel] … the trip is already IN_PROCESS` |
| 12 | | Tài xế #6 | Chi tiết #110 | Complete | `sp_Order_UpdateLifecycle` | COMPLETED; sổ giao dịch: EARNING / COMMISSION / COD |
| 13 | | Khách #1 | My orders | Dòng 110 → Rate 5 sao; mở #110 thấy không còn nút Delete | `sp_Order_UpdateLifecycle` | Đã đánh giá; AvgRating của tài xế #6 cập nhật |
| 14 | | Khách #1 | My orders | Dòng 101 (IDLE) → Delete | `sp_Order_Delete` | Xoá được (đơn nháp, chưa ai nhận) |
| 15 | | Nhân viên #12 | Orders | Lọc: trạng thái ASSIGNING, SĐT 0901, sắp xếp Highest | `sp_Order_SearchDetailed` | Ra đơn 102; chân trang hiện câu CALL kèm tham số |
| 16 | | Nhân viên #12 | Orders | From date sau To date | `sp_Order_SearchDetailed` | `[Search_Input] From date … is after To date …` |
| 17 | | Nhân viên #12 | Orders | Dòng 102 → Cancel, có lý do | `sp_Order_UpdateLifecycle` | `[C12_Permission] Staff #12 lacks CANCEL_ORDER` |
| 18 | | Nhân viên #11 | Orders | Dòng 102 → Cancel không lý do, rồi có lý do | `sp_Order_UpdateLifecycle` | `[C7_Cancel]` bắt buộc lý do; sau đó CANCELLED + REFUND 40.000 |
| 19 | | Tài xế #7 | Orders | Dòng 103 (đơn của mình) → Withdraw (lần 4 → 5) | `sp_Order_UpdateLifecycle` | Đơn bị SYSTEM huỷ, hoàn 35.000 |
| 20 | | Nhân viên #11 | Drivers | Xem cột giấy tờ; mở tài xế #9 và #10 | SELECT + hai function §2.4 | #9 bảo hiểm EXPIRED, #10 thẻ hành nghề EXPIRED |
| 21 | | Nhân viên #11 | Analytics (§3.3) | KPI: mọi thành phố, 2026-10-01 → hôm nay, số đơn tối thiểu 2 | `sp_Service_RevenueAndDriverKPI` | HAVING giữ SGN Bike; VAN biến mất |
| 22 | | Nhân viên #11 | Analytics | Settlement: tài xế #6 | `fn_CalculateDriverNetSettlement` | Số đơn / phí / hoa hồng / COD / thực nhận |
| 23 | | Nhân viên #11 | Analytics | Fleet: chủ xe #1 rồi #4, ngày tham chiếu 2026-11-05 | `fn_EvaluateFleetCompliance` | Điểm 100 DISPATCH=OK; điểm 75 BLOCKED |

**Bước phụ (C6):** đơn 101 (IDLE, hẹn 31/12). Đăng nhập tài xế #6 → Accept → `[C6_Schedule] … drivers can accept it from …`. Làm trước bước 14 vì bước 14 xoá đơn 101.

## 3. Hỏi đáp cuối

- Mỗi người giải thích đối tượng §2 của mình và ít nhất một đối tượng của bạn khác.
- Câu hỏi hay gặp và đáp án: [Question.md](Question.md). Câu 52 có sẵn các lệnh "gõ sai luật" để chứng minh DB tự chặn.
- Mỗi bước đều có phiên bản SQL thuần trong `tests/test_<mục>_*.sql` (in PASS/FAIL), mở bằng Workbench nếu thầy muốn xem.
