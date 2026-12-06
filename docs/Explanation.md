# Giải thích A2: code đã làm gì cho từng yêu cầu của đề

> Tài liệu nội bộ của nhóm (thư mục `docs/` sẽ bị xoá trước khi nộp). Kịch bản demo: [Live_script.md](Live_script.md) · Thuyết trình: [Presentation_script.md](Presentation_script.md) · FD: [FD_analysis.md](FD_analysis.md).

Tài liệu này đi theo đúng thứ tự các mục của đề A2 (1.1 → 3.3). Ở mỗi mục có:

- **Đề yêu cầu gì**: tóm tắt yêu cầu.
- **Code làm gì**: đối tượng nào, nằm ở file nào.
- **Vì sao như vậy**: chọn lựa thiết kế, chỗ dễ bị hỏi khi vấn đáp.
- **Cách demo**: câu lệnh hoặc thao tác để chứng minh.

Bài toán là Ahamove (giao hàng). Lược đồ lấy từ A1: 23 quan hệ, 13 nhóm ràng buộc C1–C13. Hệ quản trị là MySQL 8, ứng dụng viết bằng Flask.

---

## 0. Bức tranh tổng thể

```text
sql/01_schema.sql          §1.1  23 bảng + PK/FK/UNIQUE/CHECK
sql/02_seed.sql            §1.2  dữ liệu mẫu (>= 5 dòng/bảng)
sql/03_programmability.sql §2    procedure, trigger, function
sql/reset_demo.sh                nạp lại 3 file trên (01 tự xoá và tạo lại DB)
tests/*.sql + run_all.sh         kịch bản kiểm thử, in PASS/FAIL
app/                       §3    web Flask gọi các procedure/function
presentation/                    slide thuyết trình (Beamer, nộp kèm)
```

**Ý nghĩa các nhóm ràng buộc C1–C13 (từ A1), dùng làm mã lỗi:**

| Mã | Nội dung |
|---|---|
| C1 | Lộ trình: 1 điểm lấy + 1..MaxStops điểm giao, thông tin liên hệ hợp lệ |
| C2 | Tổng COD không vượt MaxCOD của dịch vụ |
| C3 | Hình thức thanh toán; ví đủ tiền khi trả bằng BALANCE |
| C4 | Cách tính phí (phí quãng đường, phí điểm dừng, phí yêu cầu đặc biệt, giảm giá, hoa hồng) |
| C5 | Yêu cầu đặc biệt phải được dịch vụ cung cấp, số lượng nằm trong giới hạn |
| C6 | Vòng đời trạng thái đơn; đơn hẹn giờ phải đặt trước ≥ 15 phút |
| C7 | Huỷ đơn / tài xế rút đơn (rút 5 lần thì hệ thống tự huỷ) |
| C8 | Điều kiện để tài xế được nhận đơn |
| C9 | Đánh giá đơn; thứ tự thời gian; mức cảnh báo giấy tờ xe |
| C10 | Quyền sở hữu: tài khoản đối tác, quan hệ cha–con |
| C11 | Sổ giao dịch và số dư ví (không được thấp hơn −CreditLimit) |
| C12 | Quyền của nhân viên |
| C13 | Khuyến mãi (thời hạn, mức giảm tối đa) |

**Quy ước báo lỗi:** mọi lỗi nghiệp vụ dùng `SIGNAL SQLSTATE '45000'`, thông điệp có dạng `[MãRàngBuộc] giải thích cụ thể`. Ví dụ: `[C3_Wallet] Customer #2 can spend 30,000 VND but the order costs 118,000 VND.` Không có lỗi chung chung kiểu "Data input error!", đúng như đề yêu cầu.

Thủ tục phụ `_raise(msg)` cho phép ghép thông điệp động. MySQL chỉ giữ tối đa 128 ký tự cho thông điệp nên `_raise` cắt bằng `LEFT(...,128)`. Các đối tượng có tiền tố `_` là hàm/thủ tục hỗ trợ, không phải mục chấm điểm.

---

## 1. Tạo bảng và dữ liệu mẫu (3 điểm)

### 1.1 Tạo bảng + ràng buộc (2 điểm), file `sql/01_schema.sql`

**Đề yêu cầu:** cài đặt TẤT CẢ các bảng, gồm khoá chính, khoá ngoại, ràng buộc dữ liệu và ràng buộc ngữ nghĩa của A1. Ràng buộc nào viết được ngay trong `CREATE TABLE` thì KHÔNG được dùng trigger.

**Code làm gì:**

1. **23 bảng, tạo theo thứ tự phụ thuộc:**
   - Danh mục: `CITY`, `SPECIAL_REQUEST`, `PROMOTION`, `SERVICE`, `SERVICE_REQUEST`.
   - Tài khoản: `ACCOUNT`, `CUSTOMER`, `DRIVER`, `STAFF`, `STAFF_PERMISSION`.
   - Đối tác: `PARTNER`, `PARTNER_ROLE`, `ROLE_PERMISSION`.
   - Đội xe: `OWNER`, `VEHICLE`, `VEHICLE_DOC`, `OPERATION`.
   - Đơn hàng: `ORDER`, `PATH_POINT`, `ORDER_REQUEST`, `ORDER_ITEM`, `PROOF_PHOTO`, `TRANSACTION`.

2. **Khoá:**
   - Dùng khoá thay thế `AccountID` cho mọi loại tài khoản (kế thừa ACCOUNT → CUSTOMER/DRIVER/STAFF).
   - Thực thể yếu (`PATH_POINT`, `ORDER_ITEM`, `PROOF_PHOTO`, `ORDER_REQUEST`, `VEHICLE_DOC`, …) dùng khoá ghép và `ON DELETE CASCADE`: xoá đơn thì các dòng con mất theo.
   - `ORDER.OrderID` và `TRANSACTION.TxnID` là `AUTO_INCREMENT`.

3. **UNIQUE:**
   - Thông tin định danh: số điện thoại, email, CCCD tài xế, số khung xe, mã vận đơn (`TrackingNumber`), API key của đối tác.
   - `uk_order_one_active_per_driver` (functional index): mỗi tài xế chỉ có tối đa 1 đơn đang hoạt động. Đây là "chốt chặn cuối" khi hai thao tác giao đơn chạy song song.
   - `uk_txn_cod_point (OrderID, SeqNo)` và `uk_txn_order_type ((CASE WHEN TxnType <> 'COD' THEN OrderID END), TxnType)`: mỗi điểm giao nộp COD đúng một lần; mỗi đơn có tối đa một PAYMENT / REFUND / COMMISSION / EARNING (C11). Đây là các **khoá có điều kiện** suy ra từ FD (xem [FD_analysis.md](FD_analysis.md) §3.4). Mẹo: UNIQUE cho phép nhiều NULL, nên các dòng không thuộc điều kiện (TOPUP, COD) cho ra NULL và không bao giờ trùng.
   - Mọi khoá dự tuyển ngoài khoá chính đều có UNIQUE. Phân tích FD đầy đủ của 23 bảng (khoá, dạng chuẩn, FD giữ có chủ ý): [FD_analysis.md](FD_analysis.md).

   **Thuộc tính dẫn xuất của EERD:** `ORDER.TotalFee` và `DRIVER.AvgRating` được lưu và tính bằng procedure/trigger. `VEHICLE_DOC.AlertLevel` **không** lưu (đúng như bảng mapping của A1): nó phụ thuộc ngày hôm nay chứ không phụ thuộc cột nào, nên được tính khi đọc bằng `fn_EvaluateFleetCompliance`.

4. **CHECK cho mọi quy tắc chỉ cần đọc 1 dòng.** Một số CHECK tiêu biểu:

   | CHECK | Ràng buộc |
   |---|---|
   | `chk_account_phone` `REGEXP '^0[0-9]{9}$'`, `chk_account_email` | định dạng SĐT/email |
   | `chk_order_total_fee` `TotalFee = DistanceFee + StopFee + RequestFee - Discount` | C4 |
   | `chk_order_promo_discount`: không có mã khuyến mãi thì `Discount = 0` | C13 |
   | `chk_order_schedule`: `ScheduledAt >= CreatedAt + 15 phút`; `chk_order_idle_scheduled`: IDLE ⇔ là đơn hẹn giờ | C6 |
   | `chk_order_driver_status`: có `DriverID`/`AcceptedAt` ⇔ trạng thái ACCEPTED/IN_PROCESS/COMPLETED | C6 |
   | `chk_order_started`, `chk_order_completed`: có `StartedAt`/`CompletedAt` đúng lúc | C6 |
   | `chk_order_time_order`: `CreatedAt ≤ AcceptedAt ≤ StartedAt ≤ CompletedAt` | C9 |
   | `chk_order_rating_completed`: chỉ đơn COMPLETED mới có sao; có bình luận thì phải có sao | C9 |
   | `chk_order_cancelled` / `_canceller` / `_cancel_reason`: CANCELLED ⇔ có thông tin huỷ; huỷ bởi STAFF/SYSTEM thì phải có lý do | C7 |
   | `chk_order_withdraw` `WithdrawCount BETWEEN 0 AND 5` | C7 |
   | `chk_path_tracking`: chỉ điểm giao (SeqNo > 0) mới có mã vận đơn | C1 |
   | `chk_txn_sign`: dấu số tiền theo loại giao dịch (PAYMENT/COMMISSION/COD âm, TOPUP/REFUND/EARNING dương) | C11 |
   | `chk_txn_order_link`: TOPUP không gắn đơn, mọi loại khác phải gắn đơn | C11 |
   | `chk_customer_balance`, `chk_driver_balance` `Balance >= -CreditLimit` | C11 |
   | `chk_customer_partner_links`: có vai trò/tài khoản cha thì phải thuộc một đối tác; `chk_customer_not_own_parent` | C10 |
   | `chk_promo_percentage_cap` (phần trăm ≤ 100), `chk_promo_window` (`ValidFrom < ValidTo`) | C13 |
   | `chk_vehicle_doc_dates` (`IssueDate < ExpiryDate`), `chk_driver_avg_rating` (0..5) | |

5. **Ràng buộc cần đọc bảng khác thì không dùng CHECK được** (MySQL cấm subquery trong CHECK). Các ràng buộc này nằm ở `03_programmability.sql` dưới dạng procedure/trigger:
   - C3 ví đủ tiền (đọc số dư khách hàng).
   - C5 yêu cầu đặc biệt (đọc `SERVICE_REQUEST`).
   - C8 tài xế đủ điều kiện (đọc 8 bảng).
   - C10 quan hệ cha–con (đọc dòng `CUSTOMER` khác).
   - C11 tổng sổ giao dịch.

   Section **§1.1** cuối file 03 gom thêm các ràng buộc nhiều bảng khác của A1. Mỗi cái là một trigger nhỏ, kiểm tra trong `tests/test_1_1_a1_rules.sql`:

   | Ràng buộc A1 | Trigger | Chặn câu lệnh nào |
   |---|---|---|
   | ACCOUNT chia **toàn phần, rời nhau** theo `AccountType` | `trg_Customer_BeforeInsert_C10`, `trg_Driver_BeforeInsert_C12`, `trg_Staff_BeforeInsert_Type`, `trg_Account_BeforeUpdate_Type` | Thêm tài khoản vào bảng con không đúng loại; đổi `AccountType` |
   | C12 người xác minh tài xế phải có quyền `VERIFY_DRIVER` | `trg_Driver_Before*_C12` | Gán `VerifiedBy` là nhân viên không có quyền |
   | C12 OWNER là đúng một tài xế **hoặc** một đối tác; xe không đổi chủ | `trg_Driver_*`, `trg_Partner_*`, `trg_Owner_BeforeUpdate_Type`, `trg_Vehicle_BeforeUpdate_Owner` | Gán OwnerID sai loại; đổi `OwnerType`; đổi chủ xe |
   | C11 PAYMENT/REFUND thuộc khách của đơn; EARNING/COMMISSION/COD thuộc tài xế của đơn; COD khớp điểm giao SUCCESS và đúng số tiền | `trg_Txn_Before*_Owner` | Ghi giao dịch cho sai người hoặc sai số tiền COD |
   | C6 vòng đời: chỉ đi IDLE→ASSIGNING/ACCEPTED, ASSIGNING→ACCEPTED, ACCEPTED→ASSIGNING/IN_PROCESS, IN_PROCESS→COMPLETED, hoặc → CANCELLED; COMPLETED cần mọi điểm giao đã đánh dấu; đơn COMPLETED/CANCELLED là lịch sử, chỉ được đánh giá **một lần** (C9) | `trg_Order_BeforeUpdate_Lifecycle` (chạy trước trigger C8 nhờ `PRECEDES`) | Nhảy trạng thái sai; sửa đơn đã kết thúc; đánh giá lần hai |
   | C6 điểm giao chỉ đánh dấu một lần; ảnh xác nhận chỉ gắn vào điểm đã đánh dấu | `trg_PathPoint_BeforeUpdate_MarkOnce`, `trg_ProofPhoto_BeforeInsert_Marked` | Đổi SUCCESS thành FAILED; thêm ảnh cho điểm còn PENDING |
   | C7 người huỷ: `CancelledBy` phải là tài khoản đúng loại `CancelledByType`; khách chỉ huỷ đơn của mình; nhân viên cần quyền CANCEL_ORDER | `trg_Order_BeforeInsert_Canceller` + `trg_Order_BeforeUpdate_Lifecycle` (gọi `_assert_canceller`) | Ghi người huỷ sai loại hoặc không có quyền |
   | C5 yêu cầu loại có/không (BOOLEAN) thì MaxInput = 1 | `trg_ServiceRequest_Before{Insert,Update}_C5`, `trg_SpecialRequest_BeforeUpdate_C5` | Cho EXPRESS tối đa 3; đổi LOADING thành BOOLEAN khi đang có MaxInput 5 |

   Phần "toàn phần" (mọi ACCOUNT phải có dòng ở bảng con) không kiểm tra được lúc INSERT, vì ACCOUNT luôn được thêm trước bảng con. Phần này do quy trình tạo tài khoản bảo đảm.

   Đây chính là lập luận cho câu "constraints that can be enforced in table creation should not use triggers".

**Vì sao như vậy:** CHECK chạy với mọi câu lệnh INSERT/UPDATE, kể cả khi ai đó sửa thẳng trong Workbench, nên an toàn hơn kiểm tra trong ứng dụng. Trigger chỉ dùng khi bắt buộc phải đọc dòng hoặc bảng khác.

**Cách demo:** thử chèn một dòng vi phạm, ví dụ:

```sql
UPDATE ACCOUNT SET PhoneNumber = '123' WHERE AccountID = 1;
```

Lệnh này bị chặn với lỗi `Check constraint 'chk_account_phone' is violated`.

### 1.2 Dữ liệu mẫu (1 điểm), file `sql/02_seed.sql`

**Đề yêu cầu:** dữ liệu có ý nghĩa, mỗi bảng ≥ 5 dòng.

**Số dòng thực tế sau khi reset:**

| Bảng | Số dòng |
|---|---|
| ACCOUNT | 18 |
| CITY | 5 |
| CUSTOMER | 8 |
| DRIVER | 5 |
| STAFF | 5 |
| STAFF_PERMISSION | 6 |
| OWNER | 6 |
| VEHICLE | 6 |
| VEHICLE_DOC | 8 |
| OPERATION | 6 |
| PARTNER | 5 |
| PARTNER_ROLE | 11 |
| ROLE_PERMISSION | 31 |
| SERVICE | 6 |
| SPECIAL_REQUEST | 5 |
| SERVICE_REQUEST | 9 |
| PROMOTION | 5 |
| ORDER | 9 |
| PATH_POINT | 21 |
| ORDER_REQUEST | 6 |
| ORDER_ITEM | 11 |
| PROOF_PHOTO | 7 |
| TRANSACTION | 23 |

**"Có ý nghĩa" ở đây nghĩa là:**

- **Tên, địa chỉ là tiếng Việt thật.** Đối tác là các chuỗi cửa hàng (cà phê, nhà thuốc, siêu thị, sách, sàn TMĐT). Giá cước theo từng thành phố và từng loại xe.
- **Mỗi dòng có vai trò trong kịch bản demo** (ghi ở đầu file seed):

  | Vai trò | ID |
  |---|---|
  | Khách hàng | 1: ví nhiều tiền (happy path); 2: ví ít tiền (demo lỗi C3); 3, 4, 16, 17, 18: tài khoản tích hợp của đối tác; 5: tài khoản con của 3 |
  | Tài xế | 6: sẵn sàng; 7: đang bận đơn 103; 8: chưa xác minh; 9: bảo hiểm xe hết hạn 03/11/2026; 10: đang chạy xe tải của đối tác |
  | Nhân viên | 11: có quyền huỷ đơn; 12: không có quyền huỷ (demo lỗi C12) |
  | Đơn hàng | 101 IDLE (hẹn giờ), 102 ASSIGNING, 103 ACCEPTED (đã bị rút 4 lần), 104 IN_PROCESS, 105/106/107/109 COMPLETED, 108 CANCELLED. Đủ mọi trạng thái để demo nút bấm. |

- **Dữ liệu tự nhất quán:**
  - Phí trong đơn khớp bảng giá.
  - Đơn trả bằng BALANCE có giao dịch PAYMENT.
  - Đơn hoàn thành có COMMISSION/EARNING/COD.
  - Đơn bị huỷ có REFUND.
  - Cuối file, `Balance` được tính lại bằng `SUM(TRANSACTION.Amount)` nên số dư luôn khớp sổ giao dịch.
- **Nạp khi vẫn bật kiểm tra khoá ngoại** (`FOREIGN_KEY_CHECKS = 1`), theo thứ tự phụ thuộc. Vì vậy mọi dòng phải qua được FK và CHECK.

---

## 2. Trigger, procedure, function (4 điểm), file `sql/03_programmability.sql`

### 2.1 Procedure thêm / sửa / xoá trên MỘT bảng: `ORDER` (1 điểm)

**Đề yêu cầu:** kiểm tra hợp lệ đủ mọi ràng buộc, thông điệp lỗi cụ thể. Riêng thủ tục xoá phải nói rõ khi nào được xoá, khi nào không, và vì sao cần xoá.

Có 4 procedure, đều dùng chung một khuôn:

1. Kiểm tra dữ liệu, sai thì `_raise` ra lỗi cụ thể.
2. `START TRANSACTION`, ghi dữ liệu, `COMMIT`.
3. `EXIT HANDLER FOR SQLEXCEPTION` làm `ROLLBACK` + `RESIGNAL`, nên lỗi ở bất kỳ bước nào cũng không để lại dữ liệu ghi dở.

#### a) THÊM: `sp_Order_Create(...)`

**Tham số:** khách hàng, thành phố + loại dịch vụ, hình thức thanh toán, quãng đường (`NULL` = để MySQL tự ước tính từ địa chỉ), khối lượng, mã khuyến mãi, giờ hẹn, thông tin điểm lấy hàng, và **danh sách điểm giao dạng JSON**:

```json
[{"address":"...","name":"...","mobile":"09xxxxxxxx","cod":150000}, ...]
```

**Các bước kiểm tra, theo thứ tự:**

| Kiểm tra | Mã lỗi |
|---|---|
| Khách hàng tồn tại và đang ACTIVE | `Order_Input` |
| Dịch vụ (thành phố + nhóm) tồn tại | `Order_Input` |
| Hình thức thanh toán thuộc CASH / CASH_BY_RECIPIENT / BALANCE | C3 |
| Quãng đường (nếu nhập) > 0, khối lượng > 0 | C4 |
| Giờ hẹn (nếu có) ≥ hiện tại + 15 phút | C6 |
| Mã khuyến mãi tồn tại và còn hạn (`_assert_promo`) | C13 |
| Điểm lấy hàng có địa chỉ, tên, SĐT 10 số bắt đầu bằng 0 (`_assert_contact`) | |
| Số điểm giao từ 1 đến `MaxStops` của dịch vụ | C1 |
| CASH_BY_RECIPIENT (người nhận trả tiền) chỉ khi có đúng 1 điểm giao | C3 |
| Từng điểm giao hợp lệ. JSON được đọc thành bảng tạm bằng `JSON_TABLE`, sau đó một câu SELECT tìm điểm sai đầu tiên. Ví dụ lỗi: `[C1_Route] Drop-off #2: mobile must be 10 digits starting with 0.` | C1 |
| Tổng COD ≤ `MaxCOD` | C2 |
| Nếu trả bằng BALANCE: `Balance + CreditLimit ≥ TotalFee` (`_assert_wallet`) | C3 |

**Ước tính quãng đường** (khi tham số distance là `NULL`; giao diện luôn truyền `NULL`):

- `_geocode(city, address)` đóng vai **dịch vụ bản đồ giả lập**, vì app thật sẽ gọi API bản đồ:
  - Địa chỉ đã từng giao trong cùng thành phố thì dùng lại toạ độ thật đã lưu trong `PATH_POINT` (seed có sẵn).
  - Địa chỉ mới thì sinh một toạ độ giả nhưng **cố định** từ `CRC32` của chuỗi địa chỉ, lệch tối đa khoảng ±9 km quanh trung tâm thành phố. Cùng một địa chỉ (không phân biệt hoa/thường, khoảng trắng) luôn ra cùng một điểm, nên cùng lộ trình thì luôn cùng giá.
- `fn_EstimateRouteKm(city, pickup, dropoffs)` cộng dồn từng chặng: lấy hàng → giao 1 → giao 2 … Mỗi chặng là khoảng cách đường chim bay `ST_Distance_Sphere`, nhân **hệ số đường đi 1.3**, làm tròn 0,1 km, tối thiểu 0,5 km.
- Toạ độ được lưu vào `PATH_POINT.Lat/Lng` (giao diện không hiển thị, chỉ dùng để tính km).

**Tính phí tại thời điểm tạo đơn (C4):**

- `DistanceFee = BaseFee + PerKmFee × km`
- `StopFee = StopFee × (số điểm giao − 1)`
- `Discount`: tính bằng `_promo_discount`. Giảm cố định hoặc theo phần trăm, nhưng không vượt `MaxDiscount` và không vượt số phí.
- `TotalFee = DistanceFee + StopFee − Discount`
- Phí yêu cầu đặc biệt (`RequestFee`) lúc này bằng 0; trigger ở §2.2.2 sẽ thêm vào sau.

**Ghi dữ liệu trong một giao dịch:**

- 1 dòng `ORDER`. Có giờ hẹn thì trạng thái `IDLE`, không thì `ASSIGNING`.
- Các dòng `PATH_POINT`: SeqNo 0 là điểm lấy hàng; 1..n là điểm giao, mỗi điểm có mã vận đơn `AH<OrderID>-<n>`.
- Nếu trả bằng BALANCE: thêm giao dịch `PAYMENT = −TotalFee`. Trigger ở §2.2.2 tự trừ ví.

Procedure trả về `OrderID, Status, TotalFee` để giao diện hiển thị.

#### b) SỬA: hai procedure

`sp_Order_UpdateDetails(order, actor, weight, promo, scheduledAt, requests)` sửa thông tin đơn **và yêu cầu đặc biệt**:

- Chỉ khách hàng đặt đơn mới được sửa (C10).
- Chỉ sửa được khi đơn còn IDLE/ASSIGNING, tức chưa có tài xế nhận (C6).
- Kiểm tra lại kg, giờ hẹn và khuyến mãi. Khuyến mãi được xét theo ngày tạo đơn, không theo ngày sửa.
- **Không sửa lộ trình và quãng đường:** km do MySQL ước tính từ địa chỉ lúc tạo đơn và phí quãng đường bị đóng băng (C4). Muốn đổi điểm lấy/giao thì huỷ đơn (miễn phí khi chưa có tài xế) rồi đặt lại. Lý do không cho sửa: đổi lộ trình kéo theo C1 (số điểm, SeqNo liên tiếp), C2 (COD), C3 (CASH_BY_RECIPIENT chỉ 1 điểm giao), tính lại km/phí/ví, và các bảng `ORDER_ITEM`, `TRANSACTION` (COD) trỏ vào `(OrderID, SeqNo)`.
- `requests` là `NULL` (giữ nguyên) hoặc JSON `[{"code":"LOADING","qty":2}, ...]`, `qty = 0` nghĩa là bỏ yêu cầu. Thủ tục kiểm tra mã có tồn tại và số lượng là số nguyên ≥ 0, xoá các yêu cầu bị bỏ trước rồi mới thêm/sửa (`INSERT … ON DUPLICATE KEY UPDATE`). Mỗi dòng `ORDER_REQUEST` thay đổi sẽ kích hoạt trigger §2.2.2 để kiểm tra C5 và tính lại phí. Gộp vào đây để **mọi thay đổi trên đơn từ app đều đi qua procedure §2.1**, đúng yêu cầu chung của đề.
- Giữ nguyên `DistanceFee`, rồi gọi `_order_reprice` để tính lại giảm giá, tổng tiền, và chỉnh giao dịch PAYMENT. Nếu tổng tiền tăng, ví được kiểm tra trước.

`sp_Order_UpdateLifecycle(order, action, actor, reason, stars, comment)` là máy trạng thái của đơn:

| Hành động | Ai được làm | Chuyển trạng thái | Ghi chú |
|---|---|---|---|
| `ASSIGN_DRIVER` | tài xế | IDLE/ASSIGNING → ACCEPTED | Đơn IDLE chỉ nhận được trong vòng 15 phút trước giờ hẹn (C6). Trigger C8 kiểm tra tài xế. Tài xế chuyển sang BUSY. |
| `WITHDRAW_DRIVER` | đúng tài xế đó | ACCEPTED → ASSIGNING | Tăng `WithdrawCount`. Lần rút thứ 5 thì hệ thống tự huỷ đơn (SYSTEM) và hoàn tiền (C7). |
| `START_TRIP` | đúng tài xế đó | ACCEPTED → IN_PROCESS | Điểm lấy hàng được đánh dấu SUCCESS. |
| `COMPLETE_ORDER` | đúng tài xế đó | IN_PROCESS → COMPLETED | Ghi sổ cho tài xế: EARNING (đơn BALANCE), COMMISSION = phí × tỉ lệ hoa hồng, mỗi điểm có COD một dòng COD (C4, C11). Tài xế về ONLINE. |
| `CANCEL_ORDER` | khách của đơn (khi chưa IN_PROCESS) hoặc nhân viên có quyền `CANCEL_ORDER` + lý do | → CANCELLED | Tài xế không được huỷ (phải dùng rút đơn). Tài xế được trả về ONLINE; đơn BALANCE được hoàn tiền đầy đủ (C7, C12). |
| `RATE_ORDER` | khách của đơn | (vẫn COMPLETED) | Chỉ một lần, 1–5 sao. Cập nhật `AvgRating` của tài xế (C9). |

**Vì sao có 2 procedure sửa:** sửa thông tin đơn và chuyển trạng thái có quy tắc khác hẳn nhau. Tách ra thì mỗi procedure ngắn và dễ giải thích hơn. Gom các trạng thái vào một procedure giúp tất cả quy tắc chuyển trạng thái nằm ở một chỗ.

#### c) XOÁ: `sp_Order_Delete(order, requester)`

- **Mục đích:** xoá các đơn đặt nhầm (trùng, sai địa chỉ, đơn thử) để chúng không làm bẩn danh sách, KPI và sổ giao dịch.
- **Được xoá khi:**
  - Đơn còn IDLE/ASSIGNING **và** chưa từng có tài xế nhận (`WithdrawCount = 0`).
  - Người yêu cầu là khách của đơn hoặc nhân viên có quyền `SUPERVISE_ORDER`.
- **Không được xoá khi** đơn đã từng được nhận, đang chạy, đã hoàn thành hoặc đã huỷ. Lúc đó đơn đã là **lịch sử** (đánh giá, hoa hồng, hoàn tiền, đối soát), nên phải **huỷ** chứ không xoá. Lỗi trả về: `[Delete_Blocked] Order #110 is COMPLETED; it is history now, cancel it instead of deleting.`
- **Cách xoá:**
  1. Xoá giao dịch PAYMENT của đơn, giao dịch duy nhất mà đơn chưa nhận có thể có. Trigger §2.2.2 tự cộng tiền lại vào ví.
  2. Xoá dòng `ORDER`. Các dòng `PATH_POINT`, `ORDER_REQUEST`, `ORDER_ITEM` mất theo nhờ CASCADE.

**Cách demo:** xem `tests/test_2_1_order_crud.sql`. File này thử cả trường hợp đúng lẫn từng trường hợp sai và in PASS/FAIL.

---

### 2.2 Trigger (1 điểm)

#### 2.2.1 Ràng buộc nghiệp vụ cần trigger: **C8, điều kiện tài xế nhận đơn**

**Quy tắc:** một tài xế chỉ được giữ đơn (ACCEPTED/IN_PROCESS) khi thoả đủ các điều kiện sau:

1. Tài khoản tồn tại, là tài xế, đang ACTIVE.
2. Đã được nhân viên xác minh.
3. Không đang giữ đơn hoạt động nào khác, và đang ONLINE khi nhận đơn mới.
4. Có `OPERATION` đang ACTIVE cho đúng dịch vụ (thành phố + nhóm) của đơn.
5. Xe của operation đó:
   - đúng loại dịch vụ yêu cầu (BIKE/VAN/TRUCK);
   - đủ tải trọng cho khối lượng đơn;
   - không có giấy tờ nào đã hết hạn;
   - nếu là xe của một tài xế thì chỉ chính chủ được chạy.
6. **Ví đủ chịu chuyến đi** (khi nhận đơn mới): `Balance + CreditLimit ≥ COD phải nộp + hoa hồng − tiền thu về ví (đơn BALANCE)`. Nếu thiếu điều kiện này, tài xế nhận đơn COD lớn rồi đến lúc Complete thì bị C11 chặn (ví xuống dưới −500.000) và đơn kẹt mãi ở IN_PROCESS. Kiểm tra từ lúc nhận đơn thì không bao giờ xảy ra chuyện đó.

**Vì sao phải dùng trigger:** quy tắc cần đọc ACCOUNT, DRIVER, ORDER, OPERATION, VEHICLE, OWNER, SERVICE, VEHICLE_DOC. CHECK không làm được.

**Các thao tác DML có thể vi phạm** (đề yêu cầu chỉ rõ):

| DML | Trigger chặn |
|---|---|
| `INSERT` một `ORDER` với trạng thái ACCEPTED/IN_PROCESS ngay từ đầu | `trg_Order_BeforeInsert_DriverEligibility` |
| `UPDATE ORDER`: gán tài xế mới, chuyển sang ACCEPTED, đổi khối lượng hoặc dịch vụ khi đơn đang chạy | `trg_Order_BeforeUpdate_DriverEligibility` |
| `INSERT OPERATION` dùng xe của tài xế khác | `trg_Operation_BeforeInsert_VehicleOwner` |
| `UPDATE OPERATION` đổi xe/tài xế/dịch vụ khi operation đang dùng | `trg_Operation_BeforeUpdate_VehicleChange` |
| `DELETE OPERATION` khi tài xế đang chạy đơn của dịch vụ đó | `trg_Operation_BeforeDelete_ActiveOrder` |

Hai trigger trên `ORDER` gọi chung thủ tục `_assert_driver_eligibility`. Thủ tục này kiểm tra lần lượt từng điều kiện và báo đúng điều kiện bị vi phạm:

```text
[C8_Eligibility] Driver #9, Order #110: 59-X1 999.99 INSURANCE expired on 2026-11-03.
[C8_Eligibility] Driver #8, Order #110: driver is not verified.
[C8_Eligibility] Driver #7, Order #110: already has active order #103.
[C8_Eligibility] Driver #6, Order #110: wallet covers 432,800 VND but COD + commission need 2,009,500.
```

Ngoài trigger còn có UNIQUE index "mỗi tài xế 1 đơn hoạt động", chặn trường hợp hai lệnh giao đơn chạy đồng thời.

**Cách demo:** chạy `tests/test_2_2_1_c8_trigger.sql`, hoặc trên web: lần lượt đăng nhập bằng tài xế 9, 8, 7 rồi bấm Accept trên một đơn ASSIGNING (bị từ chối); cuối cùng đăng nhập tài xế 6 và Accept (thành công).

#### 2.2.2 Thuộc tính dẫn xuất: chuỗi **B → A**

Đề nhấn mạnh: nếu A phụ thuộc vào B thì phải tính B trước, kèm ví dụ "doanh thu cửa hàng phải tính từ tổng tiền từng đơn". Bài làm theo đúng mẫu đó:

- **B = `ORDER.RequestFee` → `Discount` → `TotalFee`** (tổng tiền của một đơn).
  - Bị ảnh hưởng bởi `INSERT`/`UPDATE`/`DELETE` trên `ORDER_REQUEST` (thêm, sửa số lượng, bỏ yêu cầu đặc biệt như bốc xếp, giao hoả tốc…).
  - Trigger: `trg_OrderReq_AfterInsert_Reprice`, `trg_OrderReq_AfterUpdate_Reprice`, `trg_OrderReq_AfterDelete_Reprice`. Mỗi trigger:
    1. `_assert_order_request`: đơn còn IDLE/ASSIGNING, tức phí chưa chốt (C4); dịch vụ có cung cấp yêu cầu đó; số lượng trong khoảng 1..MaxInput, riêng yêu cầu dạng có/không thì số lượng luôn bằng 1 (C5).
    2. `_order_reprice`:
       - `RequestFee = SUM(Price × Quantity)`
       - `Discount` tính lại vì giảm giá theo % phụ thuộc tổng phí
       - `TotalFee` tính lại
       - nếu đơn trả bằng BALANCE thì thêm/sửa/xoá giao dịch `PAYMENT` cho bằng `−TotalFee` (kiểm tra ví trước).
- **A = `CUSTOMER.Balance` / `DRIVER.Balance` = `SUM(TRANSACTION.Amount)`** (số dư ví).
  - Bị ảnh hưởng bởi `INSERT`/`UPDATE`/`DELETE` trên `TRANSACTION`.
  - Trigger: `trg_Txn_AfterInsert_SyncBalance`, `trg_Txn_AfterUpdate_SyncBalance`, `trg_Txn_AfterDelete_SyncBalance`. Mỗi trigger gọi `_sync_account_balance`: tính tổng sổ giao dịch, từ chối nếu số dư < −CreditLimit (C11), rồi ghi vào `Balance`. Khi UPDATE đổi tài khoản, cả tài khoản cũ lẫn mới đều được tính lại.

**Chuỗi phụ thuộc:**

```text
ORDER_REQUEST thay đổi
   └─► trigger B: RequestFee → Discount → TotalFee (B tính xong trước)
          └─► sửa TRANSACTION PAYMENT = −TotalFee
                 └─► trigger A: Balance = SUM(Amount)
```

A không bao giờ đọc một `TotalFee` cũ, đúng như đề yêu cầu "do not assume that the order total is already available".

**Ví dụ số liệu (demo bước 17):**

- Đơn #111 của khách #2 ban đầu có tổng 86.500 ₫, ví còn 43.500.
- Thêm `LOADING × 2` (15.000 ₫ mỗi đơn vị) → `RequestFee` = 30.000, `TotalFee` = 116.500.
- PAYMENT đổi thành −116.500 → ví khách giảm thêm 30.000, còn 13.500.

**Cách demo:** chạy `tests/test_2_2_2_derived_fee.sql`, hoặc trên trang chi tiết đơn: đổi số lượng yêu cầu đặc biệt trong *Edit details* rồi xem thẻ phí và sổ giao dịch thay đổi.

---

### 2.3 Hai procedure chỉ chứa câu truy vấn (1 điểm)

Tham số của cả hai procedure đi thẳng vào WHERE/HAVING.

#### 2.3.1 `sp_Order_SearchDetailed(city, status, payment, phoneKeyword, fromDate, toDate, sortBy)`

Đề yêu cầu: ≥ 2 bảng, có WHERE và ORDER BY, dùng bảng của §2.1.

- **JOIN 5 bảng (+1 LEFT JOIN):**
  - `ORDER ⋈ CUSTOMER ⋈ ACCOUNT` (tên, SĐT khách)
  - `⋈ SERVICE ⋈ CITY` (tên dịch vụ, thành phố)
  - `⟕ ACCOUNT` (tên tài xế; LEFT JOIN vì đơn chưa nhận thì chưa có tài xế)
- **WHERE:** mỗi tham số là một điều kiện, `NULL` nghĩa là không lọc theo điều kiện đó.
  - Từ khoá SĐT tìm bằng `LIKE '%...%'`, các ký tự `%` và `_` người dùng gõ được escape.
  - Khoảng ngày viết `>= from AND < to + 1 ngày` để lấy trọn ngày cuối và vẫn dùng được index.
- **ORDER BY:** theo `sortBy` (phí giảm dần/tăng dần, quãng đường, ngày tạo); mặc định là mới nhất trước.
- **Kiểm tra đầu vào:** ngày bắt đầu sau ngày kết thúc thì báo `[Search_Input] From date ... is after To date ...`.
- Procedure này cung cấp dữ liệu cho màn hình danh sách §3.2.

#### 2.3.2 `sp_Service_RevenueAndDriverKPI(city, startDate, endDate, minOrders, minRevenue)`

Đề yêu cầu: aggregate + GROUP BY + HAVING + WHERE + ORDER BY, join ≥ 2 bảng.

- **JOIN:** `SERVICE ⋈ CITY ⋈ ORDER ⟕ TRANSACTION`. Chỉ lấy giao dịch loại COMMISSION, mỗi đơn có tối đa 1 dòng nên không bị đếm trùng.
- **WHERE:** đơn COMPLETED, hoàn thành trong khoảng ngày, lọc theo thành phố (tuỳ chọn).
- **GROUP BY** dịch vụ. Các cột tổng hợp:

  | Cột | Cách tính |
  |---|---|
  | `CompletedOrders` | `COUNT(*)` |
  | `ActiveDrivers` | `COUNT(DISTINCT DriverID)` |
  | `GrossRevenue` | `SUM(TotalFee)` |
  | `PlatformCommission` | `−SUM(commission)` |
  | `AvgOrderValue` | `AVG(TotalFee)` |
  | `AvgRating` | `AVG(RatingStars)` |

- **HAVING:** `COUNT(*) >= minOrders AND SUM(TotalFee) >= minRevenue`.
- **ORDER BY:** doanh thu giảm dần.
- **Kiểm tra đầu vào:** ngày bắt buộc, ngày không bị ngược, số không âm, thành phố tồn tại. Sai thì báo lỗi `[KPI_Input] ...`.
- **Vì sao lấy hoa hồng từ bảng TRANSACTION thay vì tính lại theo tỉ lệ hiện tại:** nếu sau này tỉ lệ hoa hồng đổi thì lịch sử không bị viết lại (C4).

**Cách demo:**

```sql
CALL sp_Order_SearchDetailed('SGN', NULL, NULL, '0901', NULL, NULL, 'FEE_DESC');
CALL sp_Service_RevenueAndDriverKPI(NULL, '2026-10-01', CURDATE(), 2, 0);
-- tăng minOrders để thấy HAVING loại bớt dịch vụ
```

Xem thêm `tests/test_2_3_1_search.sql` và `tests/test_2_3_2_service_kpi.sql`.

---

### 2.4 Hai function: cursor + IF/LOOP + truy vấn + kiểm tra đầu vào (1 điểm)

#### 2.4.1 `fn_CalculateDriverNetSettlement(driverID, startDate, endDate)`: quyết toán tài xế

1. **Kiểm tra đầu vào:** không được NULL, ngày không ngược, tài xế phải tồn tại. Sai thì trả về chuỗi `[Settlement_Input] ...`.
2. **Cursor** duyệt các đơn COMPLETED của tài xế trong kỳ (`OPEN` → `LOOP FETCH` → `LEAVE` khi hết dữ liệu → `CLOSE`).
3. **Với mỗi đơn:**
   - Đọc giao dịch COMMISSION của đơn. Nếu không có thì tính theo tỉ lệ của dịch vụ.
   - `IF` thanh toán bằng BALANCE thì cộng vào *thu nhập ví* (nền tảng giữ tiền rồi trả cho tài xế); `ELSE` cộng vào *tiền mặt tài xế đã thu*.
   - Cộng COD của các điểm giao thành công. Đây là tiền tài xế phải nộp lại.
4. **Trả về một dòng tóm tắt:**

   ```text
   Driver #6: 2 orders | Fees … | Commission -… | Wallet earning +… | Cash kept … | COD to remit -… | Net wallet change … VND
   ```

   Trong đó `Net wallet change = earning − commission − COD`, khớp với sổ giao dịch.

Hàm khai báo `NOT DETERMINISTIC` vì kết quả phụ thuộc dữ liệu thay đổi theo thời gian.

#### 2.4.2 `fn_EvaluateFleetCompliance(ownerID, referenceDate)`: đánh giá giấy tờ đội xe

1. **Kiểm tra đầu vào:** `OwnerID` dương, ngày hợp lệ, chủ xe tồn tại. Sai thì trả về `[Fleet_Input] ...`.
2. **Cursor** duyệt giấy tờ của mọi xe thuộc chủ đó (LEFT JOIN để phát hiện xe không có giấy tờ).
3. **IF/ELSEIF** theo số ngày còn lại đến hạn (C9):

   | Mức | Số ngày còn lại |
   |---|---|
   | OK | > 30 |
   | REMINDER | 15–30 |
   | ALARM | 7–14 |
   | URGENT | < 7 hoặc đã hết hạn |

4. **Điểm** = 100 − 5×REMINDER − 15×ALARM − 25×URGENT (thấp nhất là 0).
5. **DISPATCH:**
   - `BLOCKED` nếu có giấy tờ URGENT. Liên hệ C8: tài xế sẽ bị trigger chặn khi nhận đơn.
   - `UNKNOWN` nếu có xe không có giấy tờ.
   - `OK` trong các trường hợp còn lại.

**Cách demo:**

```sql
SELECT fn_CalculateDriverNetSettlement(6, '2026-10-01', CURDATE());
SELECT fn_EvaluateFleetCompliance(1, '2026-11-05');   -- score 100, DISPATCH=OK
SELECT fn_EvaluateFleetCompliance(4, '2026-11-05');   -- score 75, BLOCKED
SELECT fn_CalculateDriverNetSettlement(999, '2026-10-01', '2026-11-30'); -- lỗi đầu vào
```

Xem thêm `tests/test_2_4_1_driver_settlement.sql` và `tests/test_2_4_2_fleet_compliance.sql`.

> **Các procedure và function không bị trùng logic** (phần "Penalties" của đề):
> - Hai procedure: một cái liệt kê/lọc từng đơn, một cái thống kê theo dịch vụ.
> - Hai function: một cái về tiền của tài xế, một cái về giấy tờ xe của chủ xe.

### Các đối tượng bổ sung (không phải mục chấm, nhưng cần giải thích được)

- **Các trigger §1.1** (xem bảng ở mục 1.1): phân loại tài khoản, C12, C11 chủ của giao dịch, C6 đơn đã kết thúc.
- **Trigger C10** trên `CUSTOMER`/`PARTNER`:
  - Tài khoản cha phải là tài khoản gốc của cùng đối tác.
  - Tài khoản con không được có con.
  - Tài khoản tích hợp phải thuộc đúng đối tác của nó.
- **`_geocode` + `fn_EstimateRouteKm`:** ước tính quãng đường từ địa chỉ (xem §2.1 a). `fn_EstimateRouteKm` dùng vòng lặp `WHILE` qua mảng JSON.
- **`sp_Wallet_TopUp(customer, amount)`:** nạp 10.000–10.000.000 ₫ (bội số 1.000). Thủ tục chỉ chèn một giao dịch `TOPUP`; trigger A của §2.2.2 tự cộng vào `Balance`.
- **`sp_Driver_SetWorkStatus(driver, status)`:** tài xế tự chuyển ONLINE/OFFLINE. Không được đặt BUSY bằng tay, vì BUSY do vòng đời đơn quyết định. Đang giữ đơn thì không đổi được trạng thái. Tài xế OFFLINE bấm Accept thì trigger C8 từ chối.

---

## 3. Ứng dụng (3 điểm), thư mục `app/`

**Kiến trúc:** Flask + Jinja2 + Bootstrap 5 (đóng gói sẵn, chạy offline).

- `app/db.py`: mỗi request mở một kết nối MySQL, với các hàm `call_proc` (gọi procedure), `call_function` (gọi function) và `query` (chỉ dùng để đọc danh mục cho combo box).
- **Mọi thao tác ghi đều đi qua procedure của §2.1** (đúng yêu cầu chung của đề).
- Lỗi `SIGNAL` từ MySQL được hiển thị nguyên văn lên giao diện.
- Chân mỗi trang liệt kê chính xác các câu `CALL ...` / `SELECT fn(...)` đã gửi tới MySQL. Chi tiết này chứng minh ứng dụng **thật sự kết nối DB**, điều kiện bắt buộc để có điểm phần 3.
- Sau mỗi thao tác POST, trang chuyển hướng lại (mẫu Post/Redirect/Get) để F5 không gửi lại form.

### Đăng nhập (`/login`, file `app/routes/auth.py`)

- Nhập **số điện thoại hoặc email** để tìm tài khoản trong bảng `ACCOUNT`. Không có mật khẩu vì bảng `ACCOUNT` của A1 không có cột này.
  - Sai định dạng thì báo lỗi ngay.
  - Không tìm thấy hoặc tài khoản không ACTIVE thì báo rõ lý do.
- Danh sách tài khoản demo nằm trong `README.md` (trang đăng nhập chỉ có một ô nhập).
- Chưa đăng nhập thì mọi trang đều chuyển về `/login`.
- **Tài khoản đang đăng nhập là người thực hiện (actor) trong mọi lời gọi procedure.** Server lấy ID từ session, không tin giá trị nào gửi lên từ form.
- Giao diện đổi theo vai trò:

  | Vai trò | Thấy | Làm được |
  |---|---|---|
  | CUSTOMER | Chỉ đơn của mình. Trang danh sách truyền SĐT của chính khách vào tham số lọc SĐT của `sp_Order_SearchDetailed`; SĐT là UNIQUE nên chỉ ra đơn của khách đó. | Tạo đơn, sửa, thêm/bỏ yêu cầu đặc biệt, huỷ, xoá, đánh giá |
  | DRIVER | Đơn đang chờ nhận (IDLE/ASSIGNING) và đơn của chính mình; không có ô lọc SĐT khách; mở đơn của tài xế khác bị chuyển về danh sách | Nhận đơn (trigger C8 kiểm tra), bắt đầu, hoàn thành, rút đơn của mình; bật/tắt ONLINE |
  | STAFF | Mọi đơn, lọc được theo SĐT khách (chỉ STAFF thấy ô này); trang **Drivers**; **Analytics** | Huỷ (cần quyền CANCEL_ORDER + lý do), xoá (cần SUPERVISE_ORDER) |

  Tài xế không có nút "Decline". Thiết kế A1 không có thao tác từ chối đơn: tài xế không muốn thì không bấm Accept. Thao tác gần nhất là **Withdraw**: rút đơn sau khi đã nhận; rút 5 lần thì hệ thống tự huỷ đơn (C7).

- Nút bấm chỉ để tiện dùng. Nếu ai đó tự gửi request giả, DB vẫn chặn (C7, C10, C12, …) và trả về thông điệp cụ thể.

### 3.1 Màn hình thêm / sửa / xoá trên bảng `ORDER`

- **New order** (`/orders/new`, template `order_new.html`):
  - Chỉ khách hàng mới mở được trang này; đơn được tạo cho chính khách đang đăng nhập, trang hiện số dư ví.
  - Chọn dịch vụ bằng combo box, nhập kg (**không nhập km**: MySQL ước tính từ địa chỉ), **tự gõ mã khuyến mãi** (mã không tồn tại/hết hạn thì DB báo `[C13_Promo]`), hình thức thanh toán hiển thị tên dễ hiểu (Wallet balance / Cash by sender / Cash by recipient), giờ hẹn (date-time picker), điểm lấy hàng (tên, SĐT tự điền sẵn của khách, sửa được).
  - Thêm/bớt điểm giao bằng nút **+ Add drop-off**; JS gom các dòng thành JSON.
  - Gọi `sp_Order_Create`.
  - Có kiểm tra ở trình duyệt (`required`, `pattern` SĐT, `min`) để báo lỗi sớm. Phía DB vẫn kiểm tra lại toàn bộ.
  - Khi gặp lỗi, form giữ nguyên dữ liệu đã nhập.
- **Order detail** (`/orders/<id>`, template `order_detail.html`):
  - Khách hàng không xem được đơn của người khác; tài xế chỉ xem được đơn đang chờ nhận hoặc đơn của mình.
  - **Sửa:** form Edit details gọi `sp_Order_UpdateDetails` (chỉ hiện cho khách của đơn).
  - **Yêu cầu đặc biệt:** nằm ngay trong form Edit details (mỗi yêu cầu một ô số lượng, 0 = không có), cùng gọi `sp_Order_UpdateDetails`; trigger §2.2.2 tính lại phí.
  - **Nút hành động theo vai trò + trạng thái:** Accept / Withdraw / Start / Complete / Cancel / Rate, gọi `sp_Order_UpdateLifecycle`.
  - **Xoá:** gọi `sp_Order_Delete`.
  - **Hiển thị:** thẻ phí (từng dòng phí), timeline thời gian, lộ trình kèm COD, sổ giao dịch của đơn.

### 3.2 Màn hình danh sách (gọi procedure §2.3)

**Orders** (`/orders`, template `orders_list.html`):

- **Bộ lọc = tham số của `sp_Order_SearchDetailed`:**
  - combo box: thành phố, trạng thái, hình thức thanh toán, cách sắp xếp;
  - textbox: SĐT khách (chỉ STAFF thấy; với khách hàng thì cố định là SĐT của chính họ);
  - date picker: từ ngày / đến ngày.
- **Kết quả:** bảng có badge màu theo trạng thái và số tiền định dạng ₫.
- **Thao tác ngay trên từng dòng** (đề yêu cầu "updating and deleting data directly from the list"):
  - Các nút tuỳ theo vai trò và trạng thái: Accept, Start, Complete, Withdraw, Cancel, Rate, Delete.
  - Cancel/Rate/Delete mở hộp thoại (modal) để nhập lý do huỷ, số sao hoặc xác nhận xoá.
  - Hộp thoại gọi procedure §2.1, rồi quay lại đúng danh sách với bộ lọc cũ.
- **Thêm mới:** nút New order dùng lại màn hình 3.1 (đúng ví dụ trong đề).
- **Xử lý lỗi logic:** ví dụ khách huỷ đơn đang IN_PROCESS, nhân viên không có quyền huỷ, xoá đơn đã hoàn thành. Thông báo hiện rõ ràng, ví dụ `[C7_Cancel] Customer #1 cannot cancel order #104: the trip is already IN_PROCESS.`

### 3.3 Màn hình procedure / function khác

**Analytics** (`/analytics`, template `analytics.html`, **chỉ STAFF**) có ba khối, mỗi khối là một form riêng:

1. **Service KPI** (`sp_Service_RevenueAndDriverKPI`): chọn thành phố, khoảng ngày, nhập số đơn tối thiểu và doanh thu tối thiểu. Thay đổi tham số HAVING thì thấy dịch vụ bị loại khỏi kết quả.
2. **Driver settlement** (`fn_CalculateDriverNetSettlement`): chọn tài xế và khoảng ngày; kết quả hiển thị dạng bảng gọn. Nghĩa là: tiền ví của tài xế thay đổi bao nhiêu trong kỳ (thu nhập, hoa hồng, COD phải nộp).
3. **Fleet compliance** (`fn_EvaluateFleetCompliance`): chọn **chủ xe** (tài xế tự có xe, hoặc đối tác có đội xe) và ngày tham chiếu. Báo cáo chấm điểm **giấy tờ xe** của chủ đó. Báo cáo này không kiểm tra tài xế có đủ điều kiện nhận đơn; việc đó do trigger C8 làm.

Kết quả bắt đầu bằng `[` (chuỗi lỗi do function trả về) thì hiển thị dạng cảnh báo đỏ.

### Màn hình bổ sung: My account và Drivers (`app/routes/account.py`)

- **My account** (bấm vào tên ở góc phải thanh điều hướng):
  - **Customer:**
    - Hồ sơ, đối tác và vai trò (nếu là tài khoản tích hợp).
    - **Ví:** số dư, hạn mức nợ, form **Top up** gọi `sp_Wallet_TopUp`.
    - 15 giao dịch ví gần nhất.
  - **Driver:**
    - Hồ sơ: CCCD, đã xác minh (bởi ai, lúc nào), điểm đánh giá, ví.
    - Nút **Go ONLINE / OFFLINE**.
    - Bảng **dịch vụ + xe** (OPERATION → VEHICLE → OWNER).
    - Bảng **giấy tờ xe** kèm ngày hết hạn và số ngày còn lại (giấy đã hết hạn tô đỏ).
    - Không có ô "có nhận đơn được không": điều đó chỉ do trigger C8 quyết định, app không viết lại logic C8. Không hiện lại quyết toán/điểm đội xe: hai function §2.4 chỉ nằm ở Analytics. Không xếp mức REMINDER/ALARM/URGENT bằng Python: việc đó thuộc `fn_EvaluateFleetCompliance`.
  - **Staff:** chức vụ và danh sách quyền.
- **Drivers** (chỉ STAFF): bảng mọi tài xế gồm trạng thái, đã xác minh chưa, điểm, ví, dịch vụ đang chạy, **giấy tờ sắp hết hạn nhất** (số ngày còn lại, hoặc "expired") và đơn đang giữ. Bấm vào một dòng thì mở hồ sơ giống trang My account của tài xế. Tên tài xế trong trang chi tiết đơn cũng là link tới hồ sơ.
- Các màn hình này chỉ đọc bằng SELECT. Hai thao tác ghi (nạp ví, đổi trạng thái) đều đi qua stored procedure.


---

## 4. Đối chiếu các yêu cầu chung và mục "Penalties" của đề

| Yêu cầu / rủi ro | Cách đáp ứng |
|---|---|
| Chuẩn bị SQL + dữ liệu để demo trigger/procedure/function | `tests/*.sql`: mỗi đối tượng một file, in PASS/FAIL. `./tests/run_all.sh` chạy tất cả. Kịch bản demo trên web: `docs/Live_script.md`. |
| Ứng dụng phải thật sự kết nối DB | Kết nối `ahamove_a2`; chân trang hiện câu lệnh đã chạy |
| Mọi thêm/sửa/xoá qua procedure §2.1 | Code Python không có câu `INSERT`/`UPDATE`/`DELETE` nào |
| Danh sách nhận tham số WHERE/HAVING từ textbox, combo box, date picker | Màn hình Orders và Analytics |
| Không trùng logic | Xem ghi chú ở cuối §2.4 |
| Dữ liệu mẫu đủ, có nghĩa | §1.2 (mỗi ID đều có vai trò trong demo) |
| Thành viên phải hiểu mọi đối tượng | Tài liệu này giải thích từng đối tượng; checklist ở mục 6 bên dưới |
| Mỗi thành viên viết ≥ 1 mục ở phần 2 | Bảng **Team assignment** trong `README.md` (A–E) |

## 5. Cách chạy nhanh

```bash
./sql/reset_demo.sh                    # tạo lại DB (đọc mật khẩu từ .env)
./tests/run_all.sh                     # chạy toàn bộ test (tuỳ chọn)
cd app && ../venv/bin/python run.py    # mở http://127.0.0.1:5000
```

### Chạy bằng MySQL Workbench (không cần terminal)

1. Mở kết nối `127.0.0.1:3306`, user `root`.
2. **File → Open SQL Script**, rồi bấm ⚡ (Execute) cho từng file, **đúng thứ tự**:
   1. `sql/01_schema.sql`: xoá và tạo lại database `ahamove_a2`, rồi tạo bảng + ràng buộc (§1.1).
   2. `sql/02_seed.sql`: dữ liệu mẫu (§1.2).
   3. `sql/03_programmability.sql`: procedure, trigger, function (§2).

   Mỗi file đã có sẵn `USE ahamove_a2;` nên không cần chọn schema trước.
3. **Vì sao seed phải chạy trước trigger:** dữ liệu mẫu mô tả các đơn *đang dở dang*. Ví dụ đơn 103 đã ACCEPTED bởi tài xế 7, và tài xế 7 đang BUSY. Nếu trigger C8 có trước thì nó coi đây là lượt nhận đơn mới và chặn lại. Đã thử: thứ tự 01 → 03 → 02 báo lỗi `[C8_Eligibility] Driver #7, Order #103: driver must be ONLINE to accept.` Các INSERT viết thêm **sau** file 03 sẽ đi qua trigger, nên rất hợp để demo trigger.
4. Kiểm tra nhanh: ``SELECT * FROM `ORDER`;``, `CALL sp_Order_SearchDetailed(NULL,NULL,NULL,NULL,NULL,NULL,NULL);`

## 6. Dành cho nhóm

Mỗi người chịu trách nhiệm phần của mình trong bảng **Team assignment** của `README.md`, test của phần đó, và các bước demo tương ứng trong [Live_script.md](Live_script.md). Câu hỏi ôn tập kèm đáp án: [Question.md](Question.md).

### 6.1 Phạm vi cần hiểu (theo mục Penalties của đề)

Đề phạt khi thành viên *"không hiểu mục đích và nội dung của từng function/procedure (kể cả phần mình không làm), hoặc không thực hiện được thao tác khi thuyết trình"*. Mức phạt có thể áp cho từng người hoặc cả nhóm. Đề chấm hiểu **phần SQL**, không chấm hiểu code Flask.

**Mức 1: phần mình làm (hiểu sâu).** Đọc được từng đoạn và giải thích được: kiểm tra quy tắc nào, vì sao viết như vậy, câu DML nào có thể vi phạm, lỗi trả về là gì. Thầy có thể chỉ vào bất kỳ dòng nào.

**Mức 2: mọi đối tượng phần 2 của người khác (mục đích + nội dung, không cần thuộc từng dòng).** Với mỗi đối tượng, trả lời được:

| Mục | Phải trả lời được |
|---|---|
| 2.1 CRUD `ORDER` | Kiểm tra những gì trước khi thêm/sửa? Khi nào **được xoá** và khi nào không, vì sao cần xoá? |
| 2.2.1 Trigger C8 | Ràng buộc là gì? **Câu DML nào** (INSERT/UPDATE/DELETE trên bảng nào) có thể vi phạm? Vì sao không dùng CHECK? |
| 2.2.2 Thuộc tính dẫn xuất | Chuỗi `ORDER_REQUEST → RequestFee/TotalFee (B) → TRANSACTION → Balance (A)`: vì sao B phải tính trước A? DML nào làm giá trị đổi? |
| 2.3.1 / 2.3.2 Truy vấn | Join những bảng nào? Tham số nào đi vào WHERE, tham số nào đi vào HAVING? |
| 2.4 Hai function | Cursor duyệt qua cái gì? IF/LOOP ở đâu? Kiểm tra input ra sao? Kết quả nghĩa là gì? |

Cộng thêm **phần 1**: vì sao chỗ này dùng CHECK, chỗ kia dùng trigger (CHECK chỉ thấy một dòng, cần đọc bảng khác thì phải dùng trigger), và dữ liệu mẫu "có nghĩa" ở chỗ nào.

**Functional Dependency (thầy nói sẽ hỏi nhiều nhất, ai cũng phải trả lời được):** tìm khoá bằng bao đóng, phân biệt 2NF/3NF/BCNF, vì sao ORDER và CUSTOMER chỉ đạt 2NF mà vẫn giữ, khoá có điều kiện của TRANSACTION, vì sao AlertLevel không lưu. Đọc [FD_analysis.md](FD_analysis.md) và tự trả lời phần 0 (F1–F20) của [Question.md](Question.md).

**Mức 3: app (chỉ cần biết dùng).**
- **Cần:** tự đăng nhập và làm được các bước demo của mình; biết màn hình nào gọi procedure/function nào (chân trang in sẵn câu `CALL`); nói được rằng mọi thêm/sửa/xoá đều đi qua procedure §2.1 và lỗi trên giao diện là nguyên văn `SIGNAL` từ MySQL.
- **Không cần:** Flask, route, template, session, Bootstrap.

**Có thể bỏ qua nếu không phải phần mình:** chi tiết bên trong các hàm hỗ trợ (ví dụ công thức CRC32 trong `_geocode`, chỉ cần biết "ước tính toạ độ từ địa chỉ để tính km") và các phần làm thêm (nạp ví, ONLINE/OFFLINE, trang Drivers).

**Cách ôn:** mỗi người đọc mục tương ứng trong tài liệu này, chạy file test của phần đó, rồi tự trả lời [Question.md](Question.md). Mất khoảng 15–20 phút mỗi phần, tổng 2–3 giờ.

### 6.2 Checklist trước buổi demo

- [ ] `./tests/run_all.sh` báo PASS trên DB vừa reset.
- [ ] Giải thích được phần mình làm: quy tắc nào, câu lệnh DML nào có thể vi phạm, lỗi trả về là gì.
- [ ] Giải thích được ít nhất một phần của người khác (giảng viên hỏi chéo).
- [ ] Trả lời được các câu trong [Question.md](Question.md) mà không cần nhìn đáp án, **đặc biệt phần 0 (FD)**.
- [ ] Nắm lời nói và thời gian của mình trong [Presentation_script.md](Presentation_script.md); tự chạy được khối demo của mình trong [Live_script.md](Live_script.md).

### 6.3 Quy ước làm việc

- Làm trên nhánh riêng, mở PR vào `main` khi `./tests/run_all.sh` đã PASS.
- **Trước khi nộp:** xoá thư mục `docs/` (`git rm -r docs`), kiểm tra README không còn link tới `docs/`.
