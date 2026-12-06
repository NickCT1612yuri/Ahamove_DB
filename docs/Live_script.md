# Kịch bản demo trực tiếp

> Tài liệu nội bộ của nhóm (thư mục `docs/` sẽ bị xoá trước khi nộp). Giải thích chi tiết: [Explanation.md](Explanation.md) · Câu hỏi ôn: [Question.md](Question.md).

Demo **đan xen với slide và code**, đi đúng thứ tự đề A2: mỗi mục gồm slide (hình A1) → mở code → chạy các bước dưới đây, do người phụ trách tự bấm và tự nói (xem [Presentation_script.md](Presentation_script.md)). Thứ tự khối: **D §1.1 (F) → A §2.1 (1–9) → C §2.2.1 (10–14) → B §2.2.2 (15–18) → D §2.3.1 (19–23) → E §2.3.2 (24), §2.4.1 (25) → C §2.4.2 (26)**. Bước F và 13 chạy trong Workbench, các bước còn lại chạy trên web. Mọi bước đều chạy đúng trên DB **vừa reset**, theo đúng thứ tự dưới đây (đã chạy thử toàn bộ, kết quả khớp cột cuối). Bước có ★ là bản rút gọn khi thiếu thời gian.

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
| **§1.1** | | | | | | |
| F | D | Workbench | `ahamove_a2` | `INSERT INTO ACCOUNT (AccountID, PhoneNumber, Email, Name, AccountStatus, AccountType) VALUES (99, '0901000001', 'new@example.com', 'New User', 'ACTIVE', 'CUSTOMER');` | `uk_account_phone` (FD PhoneNumber → AccountID) | `Error 1062: Duplicate entry '0901000001' for key 'account.uk_account_phone'`; không có dòng nào được thêm |
| **§2.1** | | | | | | |
| ★1 | A | Khách #1 | New order (§3.1) | SGN Bike, Payment = Wallet balance, 5 kg, gõ mã AHA50 (phần Pick-up đã tự điền tên, SĐT của khách). Lấy hàng "268 Ly Thuong Kiet, District 10"; giao "45 Nguyen Hue, District 1" (COD 150.000) và "86 Cao Thang, District 3" (nút + Add drop-off) | `sp_Order_Create`, `fn_EstimateRouteKm` | Đơn #110 ASSIGNING, ước tính 9,5 km, tổng 65.500 ₫; sổ giao dịch có PAYMENT −65.500 |
| 2 | A | Khách #1 | New order | Lần lượt: gõ mã SALE99 / gõ mã EXP2025 / bấm + Add drop-off tới 4 điểm giao / COD 2.500.000 | `sp_Order_Create` | `[C13_Promo] Promotion code SALE99 does not exist.` / `[C13_Promo] Promotion EXP2025 is only valid from 2025-01-01 to 2025-12-31.` / `[C1_Route] Service SGN/BIKE allows 1 to 3 drop-offs; got 4.` / `[C2_COD] Total COD 2,500,000 VND exceeds …`; form giữ nguyên dữ liệu đã nhập. (SĐT "123" bị trình duyệt chặn trước bằng `pattern`; DB vẫn kiểm tra lại) |
| ★3 | A | Khách #1 | Chi tiết #110 | Edit details: Weight = 3, Promotion = PCT10 → Save changes | `sp_Order_UpdateDetails` | Phí quãng đường giữ 62.500; giảm 7.050; tổng 63.450; PAYMENT −63.450; ví được trả lại 2.050 |
| 4 | A | Tài xế #6 | Orders | Dòng 101 (IDLE, hẹn 2026-12-31 09:00) → Accept | `sp_Order_UpdateLifecycle` (C6) | `[C6_Schedule] Order #101 is scheduled for 2026-12-31 09:00:00; drivers can accept it from 2026-12-31 08:45:00.` (chỉ đúng nếu demo trước 31/12/2026) |
| ★5 | A | Tài xế #6 | Chi tiết #110 | Accept, rồi Start trip | `sp_Order_UpdateLifecycle` (+ C8 cho qua) | ACCEPTED → IN_PROCESS |
| 6 | A | Khách #1 | My orders | Dòng 110 → Cancel | `sp_Order_UpdateLifecycle` | `[C7_Cancel] Customer #1 cannot cancel order #110: the trip is already IN_PROCESS.` |
| ★7 | A | Tài xế #6 | Chi tiết #110 | Complete | `sp_Order_UpdateLifecycle` | COMPLETED; sổ giao dịch: EARNING / COMMISSION / COD |
| 8 | A | Khách #1 | My orders | Dòng 110 → Rate 5 sao; mở #110 thấy không còn nút Delete | `sp_Order_UpdateLifecycle` | Đã đánh giá; AvgRating của tài xế #6 cập nhật |
| 9 | A | Khách #1 | My orders | Dòng 101 (IDLE) → Delete | `sp_Order_Delete` | Xoá được (đơn nháp, chưa ai nhận) |
| **§2.2.1** | | | | | | |
| ★10 | C | Tài xế #9 | My account → Orders | Bảng Vehicle papers: INSURANCE đỏ (expired). Orders (tài xế chỉ thấy đơn đang chờ và đơn của mình) → dòng 102 → Accept | Trigger C8 | `[C8_Eligibility] Driver #9, Order #102: 59-X1 999.99 INSURANCE expired on 2026-11-03.` |
| 11 | C | Tài xế #8, #7 | Orders | Dòng 102 → Accept | Trigger C8 | `… driver is not verified.` / `… already has active order #103.` |
| 12 | C | Tài xế #6 | My account → Orders | Go OFFLINE → Accept đơn 102 → My account → Go ONLINE | `sp_Driver_SetWorkStatus` + C8 | `[C8_Eligibility] Driver #6, Order #102: driver must be ONLINE to accept.` (nhớ bật lại ONLINE, **không** nhận 102) |
| ★13 | C | Workbench | `ahamove_a2` | ``UPDATE `ORDER` SET Status = 'ACCEPTED', DriverID = 7, AcceptedAt = NOW() WHERE OrderID = 102;`` (gõ tay, không qua procedure) | Trigger C8 | `Error 1644: [C8_Eligibility] Driver #7, Order #102: already has active order #103.`; đơn 102 không đổi |
| 14 | C | Nhân viên #11 | Drivers | Xem cột Nearest paper; mở tài xế #9 | SELECT | #9 và #10 "expired" (đỏ); hồ sơ #9 có bảng giấy tờ |
| **§2.2.2** | | | | | | |
| 15 | B | Khách #2 | New order | Wallet balance, lấy "268 Ly Thuong Kiet, District 10", giao "1 Vo Van Ngan, Thu Duc" | `sp_Order_Create` | `[C3_Wallet] Customer #2 can spend 30,000 VND but the order costs 86,500 VND. Top up or pay by CASH.` |
| ★16 | B | Khách #2 | My account | Nạp 500 (lỗi), rồi 100.000; làm lại bước 15 | `sp_Wallet_TopUp` → trigger `TRANSACTION` (A) | `[TopUp_Input] …`; ví 130.000; đơn #111 tạo được, 86.500 ₫; ví còn 43.500 |
| ★17 | B | Khách #2 | Chi tiết #111 | Edit details: LOADING = 2 → Save changes | Trigger `ORDER_REQUEST` (B) → PAYMENT → trigger `TRANSACTION` (A) | Phí yêu cầu 30.000; tổng 116.500; PAYMENT −116.500; ví còn 13.500 |
| 18 | B | Khách #2 | Chi tiết #111 | Edit details: Express = 2 → Save changes | Kiểm tra C5 trong cùng trigger | `[C5_Request] EXPRESS is a yes/no request; its quantity is always 1.` |
| **§2.3.1 + §3.2** | | | | | | |
| ★19 | D | Nhân viên #12 | Orders | Lọc: trạng thái ASSIGNING, SĐT 0901, sắp xếp Highest | `sp_Order_SearchDetailed` | Ra đơn 111 (116.500 ₫) rồi 102 (40.000 ₫); chân trang hiện câu CALL kèm tham số |
| 20 | D | Nhân viên #12 | Orders | From date sau To date | `sp_Order_SearchDetailed` | `[Search_Input] From date … is after To date …` |
| ★21 | D | Nhân viên #12 | Orders | Dòng 102 → Cancel, có lý do | `sp_Order_UpdateLifecycle` | `[C12_Permission] Staff #12 lacks the CANCEL_ORDER permission.` |
| 22 | D | Nhân viên #11 | Orders | Dòng 102 → Cancel không lý do, rồi có lý do | `sp_Order_UpdateLifecycle` | `[C7_Cancel]` bắt buộc lý do; sau đó CANCELLED + REFUND 40.000 |
| 23 | D | Tài xế #7 | Orders | Dòng 103 (đơn của mình) → Withdraw (lần 4 → 5) | `sp_Order_UpdateLifecycle` | Đơn bị SYSTEM huỷ, hoàn 35.000 |
| **§2.3.2, §2.4** | | | | | | |
| ★24 | E | Nhân viên #11 | Analytics (§3.3) | KPI: mọi thành phố, 2026-10-01 → hôm nay, số đơn tối thiểu 2 | `sp_Service_RevenueAndDriverKPI` | HAVING chỉ giữ SGN Bike; VAN biến mất |
| ★25 | E | Nhân viên #11 | Analytics | Settlement: tài xế #6 | `fn_CalculateDriverNetSettlement` | 3 đơn; phí 229.450, hoa hồng −45.890, COD −350.000; net wallet change −166.440 VND |
| ★26 | C | Nhân viên #11 | Analytics | Fleet: chủ xe #1 rồi #4, ngày tham chiếu 2026-11-05 | `fn_EvaluateFleetCompliance` | Điểm 100 DISPATCH=OK; điểm 75 BLOCKED |

## 3. Hỏi đáp cuối

- Mỗi người giải thích đối tượng §2 của mình và ít nhất một đối tượng của bạn khác.
- Câu hỏi hay gặp và đáp án: [Question.md](Question.md). Câu 52 có sẵn các lệnh "gõ sai luật" để chứng minh DB tự chặn.
