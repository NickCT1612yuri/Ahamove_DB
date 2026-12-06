# Phân tích Functional Dependency của 23 bảng

> Tài liệu nội bộ của nhóm (thư mục `docs/` sẽ bị xoá trước khi nộp). Slide tương ứng: 7–10 và phụ lục A trong `presentation/slides.pdf`. Câu hỏi ôn: [Question.md](Question.md), phần 0.

Thầy nói sẽ hỏi chủ yếu về FD. Tài liệu này giúp **cả 5 người** tự trả lời được ba câu cho bất kỳ bảng nào:

1. Bảng có những FD nào, và **vì sao** (luật nào của A1)?
2. Khoá dự tuyển là gì, chứng minh bằng bao đóng ra sao?
3. Bảng đạt dạng chuẩn nào? Nếu chưa đạt BCNF thì vì sao vẫn giữ, và DB canh gác thế nào?

---

## 1. Kiến thức cần nhớ (nói được trong 30 giây)

| Khái niệm | Định nghĩa ngắn |
|---|---|
| FD `X → Y` | Hai bộ trùng nhau trên X thì trùng nhau trên Y. Đến từ **luật nghiệp vụ**, không suy từ dữ liệu mẫu. |
| Luật Armstrong | Phản xạ (Y ⊆ X thì X → Y); tăng trưởng (X → Y thì XZ → YZ); bắc cầu (X → Y, Y → Z thì X → Z). |
| Bao đóng `X⁺` | Mọi thuộc tính suy được từ X. Tính bằng cách lặp: thấy FD nào có vế trái nằm trong tập hiện tại thì thêm vế phải. |
| Siêu khoá / khoá dự tuyển | `X⁺ = R` / siêu khoá tối thiểu. Thuộc tính nằm trong một khoá dự tuyển nào đó là **prime**. |
| 2NF | Không thuộc tính non-prime nào phụ thuộc vào **một phần** khoá. |
| 3NF | Mọi FD `X → A` không tầm thường: X là siêu khoá **hoặc** A là prime. |
| BCNF | Mọi FD `X → A` không tầm thường: X là siêu khoá. |
| Tách không mất thông tin | Tách R thành R1, R2 là lossless nếu `R1 ∩ R2 → R1` hoặc `R1 ∩ R2 → R2`. |

**Cách nhóm áp dụng cho từng bảng:**

1. Liệt kê FD từ luật C1–C13 của A1.
2. Tính bao đóng để tìm **mọi** khoá dự tuyển.
3. Khoá chính thành `PRIMARY KEY`; khoá dự tuyển còn lại thành `UNIQUE`. Khoá có điều kiện thành functional `UNIQUE` index (mẹo NULL).
4. Kiểm tra BCNF. FD không phải khoá: hoặc tách bảng, hoặc **giữ có chủ ý** và canh gác. Cùng một dòng thì dùng `CHECK`; cần dòng hoặc bảng khác thì dùng trigger.
5. Giá trị **ảnh chụp** (snapshot) và giá trị **phụ thuộc thời gian** thì không phải FD.

---

## 2. Bảng tổng hợp

Ký hiệu: `→ all` nghĩa là xác định mọi thuộc tính còn lại của bảng.

| Bảng | FD (từ luật A1) | Khoá dự tuyển | Dạng chuẩn | Cài đặt trong `01_schema.sql` |
|---|---|---|---|---|
| ACCOUNT | AccountID → all; PhoneNumber → AccountID; Email → AccountID | AccountID, PhoneNumber, Email | BCNF | PK + `uk_account_phone`, `uk_account_email` |
| CUSTOMER | AccountID → all; **ParentID → PartnerID** (C10) | AccountID | **2NF** (cố ý) | PK; trigger C10 canh gác |
| DRIVER | AccountID → all; NationalID → AccountID; OwnerID → AccountID | AccountID, NationalID, OwnerID | BCNF | PK + `uk_driver_national`, `uk_driver_owner` |
| STAFF | AccountID → Position | AccountID | BCNF | PK |
| STAFF_PERMISSION | (không có FD không tầm thường) | (StaffID, Permission) | BCNF | PK ghép |
| PARTNER | PartnerID → all; APIKey, IntegrationID, OwnerID → PartnerID | PartnerID, APIKey, IntegrationID, OwnerID | BCNF | PK + 3 UNIQUE |
| PARTNER_ROLE | (không có) | (PartnerID, RoleName) | BCNF | PK ghép |
| ROLE_PERMISSION | (không có) | (PartnerID, RoleName, Permission) | BCNF | PK ghép |
| OWNER | OwnerID → OwnerType | OwnerID | BCNF | PK |
| VEHICLE | PlateNumber → all; ChassisNo → PlateNumber | PlateNumber, ChassisNo | BCNF | PK + `uk_vehicle_chassis` |
| VEHICLE_DOC | (PlateNumber, DocType) → DocNumber, IssueDate, ExpiryDate | (PlateNumber, DocType) | BCNF | PK ghép; AlertLevel **không lưu** |
| OPERATION | (DriverID, CityID, GroupCode) → PlateNumber, ActivatedAt, OpStatus | (DriverID, CityID, GroupCode) | BCNF | PK ghép (FD duy nhất được viết trong A1) |
| CITY | CityID → CityName; CityName → CityID | CityID, CityName | BCNF | PK + `uk_city_name` |
| SERVICE | (CityID, GroupCode) → all | (CityID, GroupCode) | BCNF | PK ghép |
| SPECIAL_REQUEST | RequestCode → ReqName, RequestType | RequestCode | BCNF | PK |
| SERVICE_REQUEST | (CityID, GroupCode, RequestCode) → Price, MaxInput | (CityID, GroupCode, RequestCode) | BCNF | PK ghép; luật BOOLEAN ⇒ MaxInput = 1 là trigger C5 (cần SPECIAL_REQUEST) |
| PROMOTION | PromoCode → all | PromoCode | BCNF | PK |
| ORDER | OrderID → all; **{DistanceFee, StopFee, RequestFee, Discount} → TotalFee**; **CancelledBy → CancelledByType** | OrderID (và DriverID trong các đơn đang chạy) | **2NF** (cố ý) | PK; CHECK `chk_order_total_fee`; trigger `_assert_canceller`; `uk_order_one_active_per_driver` |
| PATH_POINT | (OrderID, SeqNo) → all; TrackingNumber → (OrderID, SeqNo) | (OrderID, SeqNo), TrackingNumber | BCNF | PK ghép + `uk_path_tracking` |
| ORDER_ITEM | (OrderID, ItemID) → Name, Price, Quantity, SeqNo | (OrderID, ItemID) | BCNF | PK ghép |
| ORDER_REQUEST | (OrderID, RequestCode) → Quantity | (OrderID, RequestCode) | BCNF | PK ghép; **không** lưu giá (đọc từ SERVICE_REQUEST) |
| PROOF_PHOTO | (OrderID, SeqNo, PhotoNo) → PhotoURL, FileSize | (OrderID, SeqNo, PhotoNo) | BCNF | PK ghép |
| TRANSACTION | TxnID → all; dòng COD: (OrderID, SeqNo) → TxnID; dòng PAYMENT/REFUND/COMMISSION/EARNING: (OrderID, TxnType) → TxnID | TxnID + 2 khoá có điều kiện | BCNF | PK + `uk_txn_cod_point`, `uk_txn_order_type` |

**Kết quả:** 21 bảng BCNF; ORDER và CUSTOMER đạt 2NF **có chủ ý**. Không bảng nào có phụ thuộc một phần khoá: mọi khoá ghép là khoá của thực thể yếu hoặc quan hệ M:N, và các thuộc tính còn lại mô tả **cả** khoá.

---

## 3. Bốn ví dụ phải trình bày được trên bảng

### 3.1 OPERATION: FD duy nhất A1 viết ra

A1 (phần mapping): *"Because vehicle is on the '1' side, PlateNumber is functionally determined by the driver and the service and is excluded from the primary key (DriverID, CityID, GroupCode)."*

- F = { DriverID CityID GroupCode → PlateNumber ActivatedAt OpStatus }.
- {DriverID, CityID, GroupCode}⁺ = R. Bỏ một thuộc tính bất kỳ thì bao đóng không còn là R (không FD nào có vế trái nằm trong tập nhỏ hơn). Vậy đây là khoá duy nhất.
- Không có `PlateNumber → DriverID`: xe của đối tác có thể do nhiều tài xế chạy. (Với xe **của tài xế** thì chỉ chính chủ được chạy, nhưng đó là luật giữa các bảng VEHICLE, OWNER, DRIVER, do trigger `_assert_operation_vehicle_owner` kiểm tra, không phải FD trong OPERATION.)
- Ứng dụng: trigger C8 dựa vào khoá này. Với tài xế và dịch vụ của đơn, nó tìm được **đúng một** xe để kiểm tra loại xe, tải trọng, giấy tờ.

### 3.2 ACCOUNT: nhiều khoá dự tuyển

- F = { AccountID → PhoneNumber Email Name AccountStatus AccountType; PhoneNumber → AccountID; Email → AccountID }.
- {PhoneNumber}⁺: {PhoneNumber} → thêm AccountID → thêm mọi cột = R. Tương tự {Email}⁺ = R.
- Ba khoá dự tuyển. Mọi vế trái đều là khoá, nên đạt BCNF.
- Chọn AccountID (khoá thay thế) làm PK. A1 giải thích: SĐT có thể đổi; nếu làm PK thì phải sửa ở mọi bảng tham chiếu, kể cả lịch sử đơn và giao dịch.
- Thiếu `UNIQUE (PhoneNumber)` thì hai dòng có thể trùng SĐT, tức là phá FD `PhoneNumber → AccountID`, và đăng nhập bằng SĐT sẽ mơ hồ.

### 3.3 ORDER: hai FD không phải khoá, giữ có chủ ý

| FD | Vì sao vi phạm 3NF | Vì sao giữ | Canh gác |
|---|---|---|---|
| {DistanceFee, StopFee, RequestFee, Discount} → TotalFee | Vế trái không phải siêu khoá; TotalFee non-prime: bắc cầu OrderID → phí → TotalFee | Đề §2.2.2 yêu cầu lưu và tính một thuộc tính dẫn xuất; báo cáo KPI cộng TotalFee | CHECK `chk_order_total_fee` (cùng dòng, nên **không** thể lệch); trigger §2.2.2 tính lại |
| CancelledBy → CancelledByType | CancelledBy không phải khoá | SYSTEM huỷ thì CancelledBy là NULL; CHECK một dòng "STAFF/SYSTEM phải có lý do" cần loại trong dòng | Trigger `_assert_canceller` (đọc ACCOUNT), gọi từ `trg_Order_BeforeInsert_Canceller` và `trg_Order_BeforeUpdate_Lifecycle` |

Nếu tách để đạt 3NF:

- TotalFee: cách duy nhất có nghĩa là **bỏ cột** và tính trong truy vấn. Như vậy không còn thuộc tính dẫn xuất cho §2.2.2. Một bảng `(DistanceFee, StopFee, RequestFee, Discount, TotalFee)` với khoá là 4 cột tiền thì vô nghĩa.
- CancelledByType: bỏ cột thì đơn SYSTEM huỷ mất thông tin "ai huỷ", và CHECK về lý do huỷ phải chuyển thành trigger.

**Câu chốt khi bị hỏi:** "Nhóm biết ORDER chỉ đạt 2NF. Đây là phi chuẩn hoá có chủ ý. Mỗi FD không phải khoá đều có CHECK hoặc trigger canh gác, nên không có bất thường cập nhật."

### 3.4 TRANSACTION: khoá có điều kiện

Luật C11:

- mỗi điểm giao nộp COD đúng một lần: với dòng COD, `(OrderID, SeqNo) → TxnID`;
- mỗi đơn có tối đa một PAYMENT, một REFUND, một COMMISSION, một EARNING: với các dòng đó, `(OrderID, TxnType) → TxnID`.

MySQL không có `UNIQUE … WHERE` (partial index), nên dùng mẹo NULL (UNIQUE cho phép nhiều NULL):

```sql
UNIQUE KEY uk_txn_cod_point (OrderID, SeqNo),          -- SeqNo chỉ khác NULL ở dòng COD
UNIQUE KEY uk_txn_order_type ((CASE WHEN TxnType <> 'COD' THEN OrderID END), TxnType)
                                                        -- TOPUP có OrderID NULL, COD cho ra NULL
```

Hệ quả: `sp_Service_RevenueAndDriverKPI` LEFT JOIN TRANSACTION theo `(OrderID, 'COMMISSION')` thì mỗi đơn khớp tối đa một dòng, nên `SUM(TotalFee)` không bị đếm trùng.

---

## 4. Trông giống FD nhưng không phải

| "FD" | Vì sao sai | Hệ quả thiết kế |
|---|---|---|
| (CityID, GroupCode, Distance) → DistanceFee | Bảng giá đổi theo thời gian; C4 đóng băng phí lúc tạo đơn | DistanceFee, StopFee là **ảnh chụp**, không dư thừa |
| (PromoCode, phí) → Discount | Điều khoản khuyến mãi có thể đổi; giảm giá đóng băng khi có tài xế nhận | Lưu Discount theo từng đơn |
| Address → (Lat, Lng) trong PATH_POINT | Địa chỉ là chữ tự do; thành phố không nằm trong PATH_POINT; toạ độ chụp một lần | Giữ cả hai |
| GroupCode → RequiredVehicleType trong SERVICE | Đúng với dữ liệu hiện tại nhưng không có luật nào nói vậy | Không vi phạm 2NF |
| (PlateNumber, DocType) → AlertLevel | Thay đổi theo **ngày hôm nay** dù không có UPDATE | Bỏ cột; tính trong `fn_EvaluateFleetCompliance` |
| AccountID → Balance = SUM(sổ giao dịch) | Đúng, nhưng là dư thừa **giữa hai bảng** | Lưu để đọc nhanh; trigger §2.2.2 A giữ cho bằng nhau |
| ORDER_REQUEST: (OrderID, RequestCode) → Price | Giá thuộc về SERVICE_REQUEST của dịch vụ của đơn | Không lưu giá; RequestFee tính bằng join |

---

## 5. FD đi vào code ở đâu (để nối sang phần của từng người)

| Người | Chỗ dùng FD | Câu nói mẫu |
|---|---|---|
| A | `sp_Order_Create` tính và lưu DistanceFee, StopFee, Discount, TotalFee cùng lúc; CHECK xác nhận công thức | "Procedure ghi cả bốn cột phí trong một câu INSERT, CHECK bảo đảm FD fees → TotalFee đúng ngay từ đầu." |
| B | Trigger B giữ FD fees → TotalFee khi yêu cầu đặc biệt đổi; trigger A giữ Balance = SUM(Amount) | "B chạy trước A vì A đọc PAYMENT do B vừa ghi." |
| C | Khoá OPERATION cho ra một xe; `uk_order_one_active_per_driver` cho DriverID → OrderID trong các đơn đang chạy | "C8 cần đúng một xe để kiểm tra, khoá của OPERATION bảo đảm điều đó." |
| D | Toàn bộ §1.1; join trong §2.3.1 đi từ khoá ngoại sang khoá, nên mỗi đơn đúng một dòng | "Mọi join đều theo FD tới khoá, nên không có dòng trùng." |
| E | GROUP BY thêm CityName, SvcName không tách nhóm (CityID → CityName); khoá có điều kiện của TRANSACTION chống đếm trùng | "MySQL ONLY_FULL_GROUP_BY chấp nhận vì chính các FD này." |
