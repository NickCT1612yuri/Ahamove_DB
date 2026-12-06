# Câu hỏi vấn đáp có thể gặp

> Tài liệu nội bộ của nhóm (thư mục `docs/` sẽ bị xoá trước khi nộp). Phạm vi cần hiểu: [Explanation.md §6.1](Explanation.md). Kịch bản demo: [Live_script.md](Live_script.md). Kịch bản thuyết trình: [Presentation_script.md](Presentation_script.md). Phân tích FD: [FD_analysis.md](FD_analysis.md).

**Cách dùng:** che đáp án, tự trả lời rồi so lại. Cột **Ai** là người trả lời chính (A–E theo bảng Team assignment), nhưng **ai cũng phải trả lời được**, vì thầy hỏi chéo.

- 🔍: câu có được từ lần review code đóng vai giảng viên. Đây là những chỗ thầy dễ "bắt bẻ" nhất.
- ⚠️: câu bẫy, hay trả lời sai.

---

## Phần 0: Functional Dependency (thầy nói sẽ hỏi nhiều nhất)

Phân tích đầy đủ từng bảng: [FD_analysis.md](FD_analysis.md). Slide tương ứng: 4–5 và phụ lục A. **Cả 5 người** phải trả lời được phần này; D trả lời chính.

**F1. FD là gì? Cho một ví dụ trong hệ thống.**
`X → Y` nghĩa là hai bộ bất kỳ trùng nhau trên X thì phải trùng nhau trên Y. FD đến từ **luật nghiệp vụ**, không phải từ dữ liệu đang có. Ví dụ A1 ghi rõ: trong OPERATION, `(DriverID, CityID, GroupCode) → PlateNumber` (với một dịch vụ, mỗi tài xế dùng đúng một xe).

**F2. Bao đóng, siêu khoá, khoá dự tuyển là gì? Tính `{PhoneNumber}⁺` trong ACCOUNT.**
- `X⁺` là tập mọi thuộc tính suy được từ X bằng các luật Armstrong (phản xạ, tăng trưởng, bắc cầu).
- Siêu khoá: `X⁺ = R`. Khoá dự tuyển: siêu khoá tối thiểu (bỏ bất kỳ thuộc tính nào thì không còn là siêu khoá).
- F của ACCOUNT: `AccountID → mọi cột`, `PhoneNumber → AccountID`, `Email → AccountID`.
- `{PhoneNumber}⁺`: bắt đầu {PhoneNumber}; nhờ `PhoneNumber → AccountID` thêm AccountID; nhờ `AccountID → …` thêm Email, Name, AccountStatus, AccountType. Kết quả = R, nên PhoneNumber là khoá dự tuyển (chỉ 1 thuộc tính nên hiển nhiên tối thiểu).
- ACCOUNT có 3 khoá dự tuyển: AccountID (chọn làm PK), PhoneNumber, Email (khai báo `UNIQUE`).

**F3. Khoá của OPERATION là gì? Chứng minh nó tối thiểu.**
F = { `DriverID CityID GroupCode → PlateNumber ActivatedAt OpStatus` }. Bao đóng của {DriverID, CityID, GroupCode} là R. Bỏ DriverID: {CityID, GroupCode}⁺ = chính nó (không FD nào có vế trái nằm gọn trong đó), tương tự khi bỏ CityID hoặc GroupCode. Vậy đây là khoá duy nhất. `PlateNumber → DriverID` **không** đúng vì xe của đối tác có thể nhiều tài xế chạy (trigger `_assert_operation_vehicle_owner` chỉ cấm điều đó với xe **của tài xế**).

**F4. Phân biệt 2NF, 3NF, BCNF.**
- **2NF:** không thuộc tính không khoá nào phụ thuộc vào **một phần** của khoá.
- **3NF:** với mọi FD không tầm thường `X → A`, hoặc X là siêu khoá, hoặc A là thuộc tính khoá (prime). Tức là không có phụ thuộc bắc cầu vào khoá qua một thuộc tính không khoá.
- **BCNF:** với mọi FD không tầm thường `X → A`, X là siêu khoá. BCNF chặt hơn 3NF.

**F5. ⚠️ Bảng ORDER đạt dạng chuẩn nào? Tại sao?**
**2NF, không đạt 3NF**, và nhóm cố ý để như vậy:
- `{DistanceFee, StopFee, RequestFee, Discount} → TotalFee`, mà vế trái không phải siêu khoá và TotalFee không phải thuộc tính khoá, nên đây là phụ thuộc bắc cầu `OrderID → phí → TotalFee`.
- `CancelledBy → CancelledByType` (một tài khoản luôn cùng một loại), cũng là phụ thuộc bắc cầu.
- Vẫn đạt 2NF vì khoá là một thuộc tính (OrderID), nên không thể có phụ thuộc vào "một phần khoá".

**F6. ⚠️ Vậy sao không chuẩn hoá ORDER lên 3NF/BCNF?**
- **TotalFee:** muốn đạt 3NF thì phải **bỏ** cột này (tính trong câu truy vấn). Nhưng đề §2.2.2 yêu cầu chọn một **thuộc tính dẫn xuất** và viết trigger tính nó, nên cột phải được lưu. Cái giá là có thể cập nhật lệch; nhóm chặn bằng CHECK `chk_order_total_fee` ngay trong dòng, nên **không thể** xảy ra bất thường cập nhật. Tách thành bảng riêng `(DistanceFee, StopFee, RequestFee, Discount, TotalFee)` thì vô nghĩa: khoá là 4 cột tiền.
- **CancelledByType:** đơn bị **SYSTEM** huỷ không có tài khoản (`CancelledBy` NULL), nên không suy được loại từ ACCOUNT. Các CHECK một dòng như "STAFF/SYSTEM huỷ thì phải có lý do" cũng cần loại nằm ngay trong dòng. Chặn lệch bằng trigger `_assert_canceller` (đọc ACCOUNT).
- Nguyên tắc: phi chuẩn hoá **có chủ ý và có canh gác**, không phải sót.

**F7. FD `CancelledBy → CancelledByType` khi CancelledBy là NULL thì sao?**
FD xét trên các bộ có CancelledBy khác NULL (đơn do khách hoặc nhân viên huỷ). Với SYSTEM, CHECK `chk_order_canceller` buộc: `CancelledBy IS NULL ⇔ (CancelledByType IS NULL OR = 'SYSTEM')`.

**F8. CUSTOMER đạt dạng chuẩn nào?**
2NF. Có `ParentID → PartnerID` (tài khoản con thuộc cùng đối tác với tài khoản cha, C10), là phụ thuộc bắc cầu. Giữ PartnerID vì tài khoản **gốc** (không có cha) vẫn cần PartnerID, và khoá ngoại ghép `(PartnerID, RoleName) → PARTNER_ROLE` cần PartnerID nằm trong dòng. Trigger C10 bảo đảm tài khoản con có cùng PartnerID với cha.

**F9. ⚠️ Một FD có kiểm tra được bằng CHECK không?**
Nói chung là **không**: FD so sánh **hai dòng** (hai bộ trùng X thì trùng Y), còn CHECK chỉ thấy **một dòng**. Ngoại lệ: nếu Y là **công thức** của X trong cùng dòng (TotalFee = tổng phí − giảm giá) thì CHECK đủ. FD mà vế trái là khoá thì dùng PRIMARY KEY/UNIQUE. FD còn lại thì dùng trigger.

**F10. TRANSACTION có "khoá có điều kiện" là sao?**
Ngoài TxnID, luật C11 cho ra:
- dòng COD: `(OrderID, SeqNo) → TxnID` (mỗi điểm giao nộp COD đúng một lần);
- dòng PAYMENT/REFUND/COMMISSION/EARNING: `(OrderID, TxnType) → TxnID` (mỗi đơn có tối đa một dòng mỗi loại).

MySQL không có "UNIQUE … WHERE", nên nhóm dùng mẹo NULL: `UNIQUE (OrderID, SeqNo)` (SeqNo chỉ khác NULL ở dòng COD) và `UNIQUE ((CASE WHEN TxnType <> 'COD' THEN OrderID END), TxnType)` (dòng COD và TOPUP cho ra NULL). Hai giá trị NULL không bao giờ trùng nhau trong UNIQUE, nên khoá chỉ áp dụng cho đúng các dòng cần.

**F11. `uk_order_one_active_per_driver` liên quan gì tới FD?**
Nó làm DriverID thành **khoá của phần đơn đang chạy**: trong các đơn ACCEPTED/IN_PROCESS, `DriverID → OrderID` (mỗi tài xế tối đa một đơn đang chạy, C8). Cùng mẹo NULL như câu F10.

**F12. ⚠️ DistanceFee = BaseFee + PerKmFee × Distance. Vậy `(CityID, GroupCode, Distance) → DistanceFee` có phải FD không? Lưu cả hai có thừa không?**
**Không phải FD**, vì bảng giá thay đổi theo thời gian: hai đơn cùng dịch vụ, cùng km nhưng tạo ở hai thời điểm có thể khác phí. C4 yêu cầu **đóng băng** phí lúc tạo đơn, nên DistanceFee là **ảnh chụp (snapshot)**, không phải dư thừa. Discount cũng vậy (điều khoản khuyến mãi thay đổi).

**F13. ⚠️ Trong SERVICE, dữ liệu cho thấy GroupCode = BIKE thì RequiredVehicleType = BIKE. Vậy có vi phạm 2NF (phụ thuộc một phần khoá) không?**
Không, vì đó **không phải luật**: một thành phố có thể chạy gói EXPRESS bằng xe VAN. FD phải là luật nghiệp vụ, không phải "trùng hợp trong dữ liệu mẫu". Nếu đó là luật thật thì phải tách ra bảng `GROUP(GroupCode, RequiredVehicleType)` để đạt 2NF.

**F14. PATH_POINT có mấy khoá dự tuyển?**
Hai: `(OrderID, SeqNo)` và `TrackingNumber` (mã vận đơn `AH<OrderID>-<SeqNo>`, UNIQUE). TrackingNumber là NULL ở điểm lấy hàng (SeqNo = 0), và UNIQUE cho phép nhiều NULL, nên nó là khoá của các **điểm giao**.

**F15. Balance có phải FD không? Sao lại lưu?**
Đúng là `AccountID → Balance`, nhưng giá trị bằng `SUM(TRANSACTION.Amount)`, tức là dư thừa **giữa hai bảng** chứ không phải trong một bảng (CUSTOMER vẫn BCNF). Lưu để đọc nhanh và để CHECK `Balance ≥ −CreditLimit` chạy được. Trigger §2.2.2 A luôn tính lại bằng SUM nên không lệch.

**F16. Dùng FD giải thích vì sao `GROUP BY s.CityID, c.CityName, s.GroupCode, s.SvcName` không làm sai số liệu KPI.**
`CityID → CityName` và `(CityID, GroupCode) → SvcName`, nên thêm CityName, SvcName vào GROUP BY không tách nhóm nào. MySQL (chế độ `ONLY_FULL_GROUP_BY`) cũng dựa vào chính các phụ thuộc này để cho phép cột không gom nhóm.

**F17. Join trong `sp_Order_SearchDetailed` có làm một đơn xuất hiện nhiều lần không? Giải thích bằng FD.**
Không. Mọi join đi từ khoá ngoại sang **khoá** của bảng kia: `CustomerID → khách`, `(CityID, GroupCode) → dịch vụ`, `CityID → thành phố`, `DriverID → tài khoản`. Mỗi đơn khớp tối đa một dòng ở mỗi bảng, nên kết quả có đúng một dòng mỗi đơn (LEFT JOIN giữ đơn chưa có tài xế).

**F18. Phép tách từ EERD sang bảng có bảo toàn thông tin (lossless) không?**
Có. Mỗi lần tách (ví dụ ORDER và PATH_POINT) có thuộc tính chung là OrderID, là khoá của ORDER, nên kết nối lại không sinh bộ giả (định lý: `R1 ∩ R2 → R1` hoặc `→ R2` thì tách không mất thông tin). Các FD đều nằm gọn trong một bảng nên cũng được bảo toàn.

**F19. Nếu lưu thêm `CustomerName` trong ORDER thì có vấn đề gì?**
`CustomerID → CustomerName` là phụ thuộc bắc cầu. Khi khách đổi tên phải sửa mọi đơn (bất thường cập nhật), sửa sót thì dữ liệu mâu thuẫn. Vì vậy tên chỉ nằm ở ACCOUNT và được lấy bằng join (§2.3.1).

**F20. Bỏ AlertLevel có làm thiếu so với A1 không?**
Không. AlertLevel trong EERD là thuộc tính **dẫn xuất** (nét đứt), và bảng mapping của A1 cũng không có cột này. Nó không phải FD trên dữ liệu đã lưu (phụ thuộc ngày tham chiếu), nên được tính bằng `fn_EvaluateFleetCompliance` (câu 7).

---

## Phần 1: Bảng, ràng buộc, dữ liệu mẫu

**1. (D) Khi nào dùng CHECK, khi nào dùng trigger?**
CHECK chỉ nhìn thấy **dòng đang ghi**, và MySQL cấm subquery trong CHECK. Quy tắc nào chỉ cần các cột của một dòng thì dùng CHECK (định dạng SĐT, `TotalFee = DistanceFee + StopFee + RequestFee − Discount`, thứ tự thời gian…). Quy tắc phải đọc dòng hoặc bảng khác thì dùng trigger (C8, C10, C11, C12, C6…). Đây đúng là ý câu "constraints that can be enforced in table creation should not use triggers" của đề.

**2. (D) Tại sao viết `` `ORDER` `` có dấu backtick?**
`ORDER` là từ khoá của SQL (`ORDER BY`), nên phải đặt trong backtick để MySQL hiểu là tên bảng.

**3. (D) `TotalFee` là thuộc tính dẫn xuất, sao vẫn có CHECK `chk_order_total_fee`?**
CHECK không *tính* giá trị mà chỉ *bảo đảm* các cột trong cùng một dòng khớp nhau. Việc tính do procedure và trigger §2.2.2 làm. Nếu ai đó UPDATE tay sai công thức thì CHECK chặn.

**4. (D, C) `UNIQUE KEY uk_order_one_active_per_driver ((CASE WHEN Status IN ('ACCEPTED','IN_PROCESS') THEN DriverID END))` để làm gì?**
Đây là index trên biểu thức (functional index). Đơn đang chạy cho ra `DriverID`, đơn khác cho ra `NULL`, mà UNIQUE cho phép nhiều NULL. Kết quả: mỗi tài xế có tối đa **một** đơn đang chạy, kể cả khi hai lệnh nhận đơn chạy **đồng thời** và trigger C8 của cả hai đều chưa thấy đơn kia. Đây là lớp chặn cuối cùng cho tình huống tranh chấp đồng thời.

**5. (D) `DRIVER.CreditLimit` có CHECK `= 500000`, vậy cột này để làm gì?**
A1 định nghĩa ví là thuộc tính ghép `Wallet(Balance, CreditLimit)` dùng chung cho CUSTOMER và DRIVER, và C11 cố định hạn mức của tài xế là 500.000. Giữ cột để công thức `Balance ≥ −CreditLimit` viết giống nhau ở cả hai bảng.

**6. 🔍 (D) A1 nói ACCOUNT chia "toàn phần, rời nhau" theo `AccountType`. Cài đặt ở đâu?**
- **Rời nhau:** trigger §1.1. Khi thêm vào CUSTOMER/DRIVER/STAFF, `AccountType` của tài khoản phải đúng tên bảng; `AccountType` không được đổi. Thử `INSERT INTO CUSTOMER (AccountID) VALUES (6)` (6 là tài xế) sẽ ra `[Account_Type] …`.
- **Toàn phần** (tài khoản nào cũng phải có dòng ở bảng con): không kiểm tra được lúc INSERT, vì ACCOUNT luôn được thêm trước bảng con. Phần này do quy trình tạo tài khoản bảo đảm. Nói thẳng như vậy.

**7. ⚠️ (C) EERD của A1 có thuộc tính dẫn xuất `AlertLevel` ở VEHICLE_DOC, sao bảng không có cột này? C9 (mức cảnh báo giấy tờ) cài ở đâu?**
Mức cảnh báo phụ thuộc vào **ngày hôm nay**, không phụ thuộc cột nào đã lưu: hôm nay OK, 20 ngày sau thành REMINDER mà không có câu UPDATE nào. Nói theo FD: `(PlateNumber, DocType) → AlertLevel` **không** phải là FD, vì cùng một dòng mà mỗi ngày cho một giá trị khác. Vì vậy cột đã bị **bỏ** (đúng như bảng mapping của A1, vốn cũng không có cột này), và mức cảnh báo được **tính khi đọc**: `fn_EvaluateFleetCompliance(owner, ngày tham chiếu)` (ngưỡng <7 / ≤14 / ≤30 ngày, đúng C9) và trang Drivers.

**8. 🔍 (A) C1 yêu cầu SeqNo liên tiếp từ 0. Nếu INSERT tay vào PATH_POINT số 0, 1, 5 thì sao?**
CHECK chặn được `SeqNo ≥ 0`, mã vận đơn chỉ có ở điểm giao, COD chỉ có ở điểm giao. Còn **tính liên tiếp** do `sp_Order_Create` bảo đảm: SeqNo sinh bằng `JSON_TABLE … FOR ORDINALITY`, và app chỉ ghi qua procedure này. INSERT tay thì không bị chặn. Đây là đơn giản hoá có chủ ý, vì trigger cho quy tắc này phải kiểm tra lại cả lộ trình sau mỗi dòng.

**9. 🔍 (A) C6: đơn hẹn giờ "tự chuyển IDLE → ASSIGNING 15 phút trước giờ hẹn". Ai chuyển?**
Không có tiến trình chạy nền. Cách làm: `ASSIGN_DRIVER` cho phép tài xế nhận đơn IDLE kể từ 15 phút trước giờ hẹn (kết quả giống như đơn đã sang ASSIGNING). Muốn chuyển thật thì dùng MySQL `EVENT` chạy mỗi phút. Tương tự, C7 "hệ thống tự huỷ khi không ai nhận kịp" cũng cần một EVENT và chưa làm. Huỷ tự động khi rút đơn lần thứ 5 thì **đã làm**.

**10. (B) Vì sao phải nạp `02_seed.sql` trước `03_programmability.sql`?**
Seed mô tả các đơn **đang dở dang** (đơn 103 ACCEPTED, tài xế 7 BUSY). Nếu trigger C8 có trước, nó coi đó là một lượt nhận đơn mới và chặn (tài xế phải ONLINE). Mọi INSERT viết **sau** file 03 đều đi qua trigger, và đó là cách demo trigger.

**11. (B) Dữ liệu mẫu "có nghĩa" ở chỗ nào?**
Mỗi ID có một vai trò trong demo: khách 1 ví nhiều tiền, khách 2 ví ít (lỗi C3), tài xế 6 đủ điều kiện, tài xế 7 đang bận, tài xế 8 chưa xác minh, tài xế 9 bảo hiểm hết hạn, nhân viên 11 có quyền huỷ, nhân viên 12 không có… Dữ liệu cũng có đủ 6 trạng thái đơn để demo mọi nhánh.

**12. (D) CUSTOMER ↔ PARTNER tham chiếu vòng nhau, tạo bảng và nạp dữ liệu kiểu gì?**
Tạo CUSTOMER trước nhưng chưa có FK sang PARTNER, tạo PARTNER, rồi `ALTER TABLE CUSTOMER ADD CONSTRAINT fk_customer_partner`. Khi nạp dữ liệu: thêm khách hàng với `PartnerID = NULL`, thêm PARTNER, rồi `UPDATE CUSTOMER SET PartnerID = …`.

---

## 2.1 Procedure thêm / sửa / xoá `ORDER`

**13. (A) `sp_Order_Create` kiểm tra những gì?**
Theo thứ tự:
1. khách tồn tại và ACTIVE;
2. dịch vụ tồn tại;
3. hình thức thanh toán (C3);
4. km > 0, kg > 0;
5. giờ hẹn ≥ 15 phút (C6);
6. mã khuyến mãi tồn tại và còn hạn (C13);
7. liên hệ điểm lấy hàng;
8. số điểm giao từ 1 đến MaxStops (C1);
9. CASH_BY_RECIPIENT chỉ khi có đúng 1 điểm giao;
10. từng điểm giao (địa chỉ, tên, SĐT, COD ≥ 0);
11. tổng COD ≤ MaxCOD (C2);
12. ước tính km;
13. tính phí (C4, C13);
14. ví đủ tiền nếu trả bằng BALANCE (C3).

Mỗi lỗi có thông điệp riêng dạng `[Mã] …`.

**14. (A) Tại sao điểm giao truyền vào dạng JSON?**
Số điểm giao thay đổi (1..MaxStops). Truyền một mảng JSON thì **một lời gọi** procedure tạo cả đơn lẫn mọi điểm trong cùng một giao dịch: thành công hết hoặc không ghi gì. `JSON_TABLE` biến mảng thành bảng tạm để kiểm tra và INSERT.

**15. (A) Vì sao phí được tính và **lưu** vào ORDER, không tính lại khi đọc?**
Theo C4, phí được **đóng băng lúc tạo đơn**: sau này đổi bảng giá dịch vụ thì đơn cũ không đổi. Hoá đơn là dữ liệu lịch sử.

**16. (A) Tại sao có hai procedure sửa?**
`sp_Order_UpdateDetails` sửa nội dung đơn (kg, mã khuyến mãi, giờ hẹn, yêu cầu đặc biệt) và chỉ khách được làm khi chưa có tài xế. `sp_Order_UpdateLifecycle` chuyển trạng thái (nhận, rút, bắt đầu, hoàn thành, huỷ, đánh giá) với quy tắc riêng cho từng vai trò. Hai loại có quy tắc khác hẳn nhau, nên tách ra cho dễ đọc. Mọi quy tắc chuyển trạng thái nằm ở một chỗ.

*Hỏi thêm: vì sao khách không sửa được điểm lấy/giao hay số km?* Lộ trình là cơ sở tính giá, và theo C4 phí quãng đường bị đóng băng lúc tạo đơn. Đổi lộ trình kéo theo C1 (số điểm, SeqNo liên tiếp), C2 (COD), C3 (CASH_BY_RECIPIENT chỉ 1 điểm giao), tính lại km, phí, ví, và cả `ORDER_ITEM`, giao dịch COD đang trỏ vào `(OrderID, SeqNo)`. Vì vậy `UpdateDetails` không có tham số km hay lộ trình; muốn đổi thì huỷ (miễn phí khi chưa có tài xế) rồi đặt lại. Đề §2.1 cũng chỉ yêu cầu thêm/sửa/xoá trên **một** bảng (ORDER).

**17. (A) Khi nào được xoá đơn? Vì sao cần xoá khi đã có huỷ?**
Chỉ xoá được đơn **chưa từng có tài xế nhận** (IDLE/ASSIGNING và `WithdrawCount = 0`), do chính khách đặt hoặc nhân viên có quyền SUPERVISE_ORDER. Mục đích là dọn đơn tạo nhầm hoặc trùng để không làm bẩn danh sách, KPI và sổ giao dịch. Đơn đã có tài xế dính tới lịch sử (đánh giá, hoa hồng, hoàn tiền), nên phải **huỷ** để giữ vết.

**18. ⚠️ (A, B) `sp_Order_Delete` xoá TRANSACTION trước rồi mới xoá ORDER. Tại sao?**
- FK `TRANSACTION → ORDER` **không** có `ON DELETE CASCADE` (sổ cái không được tự mất), nên phải xoá tay, nếu không FK chặn.
- Xoá dòng PAYMENT sẽ kích hoạt trigger §2.2.2 A, tự **trả lại tiền vào ví** khách.
- Câu hỏi nối tiếp: *"PATH_POINT, ORDER_REQUEST bị cascade xoá thì trigger ORDER_REQUEST có chạy không?"* **Không.** Trong MySQL, hành động cascade của FK **không kích hoạt trigger**. May là ở đây cũng không cần, vì đơn sắp mất.

**19. (A) `START TRANSACTION` + `DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END` để làm gì?**
Bất kỳ lỗi nào giữa chừng (kể cả lỗi do trigger bên trong ném ra) đều huỷ **mọi** thay đổi của lần gọi đó, rồi `RESIGNAL` ném nguyên lỗi gốc ra ngoài để app hiện đúng thông điệp.

**20. (A) `SELECT … FOR UPDATE` trong UpdateLifecycle để làm gì?**
Khoá dòng đơn cho tới khi COMMIT. Hai tài xế bấm Accept cùng lúc thì người sau phải chờ, và khi đọc lại sẽ thấy đơn đã ACCEPTED nên bị từ chối. Không có chuyện cả hai cùng nhận.

**21. 🔍 (A) Create kiểm tra ví **trước** `START TRANSACTION`. Hai đơn BALANCE tạo cùng lúc có làm ví âm quá hạn mức không?**
Không. Có hai lớp chặn phía sau: trigger §2.2.2 A (`_sync_account_balance`) báo lỗi `[C11_Wallet]` nếu số dư < −CreditLimit, và CHECK `chk_customer_balance`. Giao dịch đến sau bị rollback.

**22. (A) Đổi mã khuyến mãi lúc sửa đơn: kiểm tra hạn theo ngày nào?**
Theo `CreatedAt` của đơn, không phải hôm nay. C13 định nghĩa: *"an order may apply a promotion only if ValidFrom ≤ ORDER.CreatedAt ≤ ValidTo"*.

**23. (A) Vì sao procedure nhận tham số "actor" (người thực hiện)?**
Để **DB tự kiểm tra quyền**: chỉ khách của đơn được sửa (C10), khách không huỷ đơn đang chạy (C7), nhân viên cần CANCEL_ORDER (C12)… App lấy actor từ phiên đăng nhập, nhưng kể cả khi ai đó gọi procedure trực tiếp thì quy tắc vẫn được giữ.

**24. 🔍 (A) Đơn hẹn giờ còn dưới 15 phút, khách sửa cân nặng (giữ nguyên giờ hẹn) có bị báo lỗi C6 không?**
Không. Chỉ khi **đổi** sang giờ hẹn mới thì giờ đó mới phải cách hiện tại ≥ 15 phút. Lỗi này được phát hiện và sửa trong lần review.

**25. (A) Khoảng cách được ước tính thế nào? Có chính xác không?**
Không có API bản đồ, nên `_geocode` giả lập. Địa chỉ đã từng giao thì dùng lại toạ độ thật đã lưu; địa chỉ mới thì sinh một điểm **cố định** quanh trung tâm thành phố từ `CRC32` của chuỗi địa chỉ. `fn_EstimateRouteKm` cộng khoảng cách đường chim bay giữa các điểm (`ST_Distance_Sphere`) rồi nhân 1,3 cho gần với đường thật. Cách này không chính xác, nhưng **ổn định**: cùng địa chỉ thì cùng km, cùng giá.

---

## 2.2.1 Trigger ràng buộc nghiệp vụ: C8

**26. (C) Ràng buộc là gì? Những DML nào có thể vi phạm?**
Tài xế chỉ giữ được đơn khi: ACTIVE, đã xác minh, ONLINE và không giữ đơn khác, có OPERATION ACTIVE cho đúng dịch vụ, xe đúng loại, đủ tải, giấy tờ còn hạn, xe của tài xế thì chỉ chính chủ chạy, **và ví đủ chịu chuyến** (câu 28). Các DML có thể vi phạm:
- `INSERT ORDER` ở trạng thái ACCEPTED/IN_PROCESS;
- `UPDATE ORDER` (gán tài xế, đổi trạng thái, kg, dịch vụ);
- `INSERT/UPDATE/DELETE OPERATION`.

Mỗi trường hợp có một trigger.

**27. (C) Vì sao là trigger BEFORE chứ không phải AFTER?**
Phải chặn **trước khi** dòng được ghi. Ngoài ra, trigger BEFORE đọc được các giá trị `NEW.*`, nên biết đơn sắp được gán cho tài xế nào và nặng bao nhiêu.

**28. 🔍 (C) Tài xế ví −67.200 nhận đơn COD 2.000.000 thì sao?**
Bị chặn ngay lúc Accept: `[C8_Eligibility] … wallet covers 432,800 VND but COD + commission need …`. Lý do: lúc hoàn thành, sổ cái ghi `−COD − hoa hồng (+ tiền thu về ví nếu đơn BALANCE)`, mà C11 cấm ví xuống dưới −500.000. Trước lần review, tài xế vẫn nhận và bắt đầu chuyến được, nhưng đến **Complete** thì lỗi và đơn **kẹt mãi ở IN_PROCESS** (khách không huỷ được). Kiểm tra từ lúc nhận đơn giải quyết được việc này.

**29. (C) Vì sao điều kiện "phải ONLINE" chỉ áp dụng khi nhận đơn mới?**
Khi tài xế đang chạy đơn thì trạng thái là BUSY. Nếu đổi kg hoặc chuyển IN_PROCESS mà lại bắt ONLINE thì chính chuyến đang chạy bị chặn. Trigger phân biệt "lượt gán mới" (`p_NewAssignment`) với "sửa đơn đang chạy".

**30. (C) Sao không đặt các kiểm tra này trong procedure ASSIGN_DRIVER cho gọn?**
Procedure chỉ bảo vệ những ai gọi nó. Trigger bảo vệ **mọi** câu lệnh, kể cả `UPDATE` gõ tay trong Workbench. Đề yêu cầu ràng buộc phải được DB bảo đảm.

---

## 2.2.2 Trigger thuộc tính dẫn xuất

**31. (B) Thuộc tính dẫn xuất nào? Những DML nào làm nó thay đổi?**
- **B:** `ORDER.RequestFee → Discount → TotalFee`, thay đổi khi INSERT/UPDATE/DELETE trên `ORDER_REQUEST`.
- **A:** `CUSTOMER.Balance` / `DRIVER.Balance = SUM(TRANSACTION.Amount)`, thay đổi khi INSERT/UPDATE/DELETE trên `TRANSACTION`.

**32. ⚠️ (B) Tại sao B phải tính trước A?**
Ví (A) phụ thuộc giao dịch PAYMENT, mà số tiền PAYMENT = −TotalFee (B). Thứ tự chạy: trigger ORDER_REQUEST tính lại TotalFee, **sửa dòng PAYMENT**, trigger TRANSACTION chạy và tính lại Balance. A không bao giờ đọc một B cũ. Đây đúng là ví dụ của đề ("tổng doanh thu cửa hàng phải tính sau tổng tiền từng đơn").

**33. (B) Vì sao Balance được tính lại bằng `SUM(Amount)` thay vì `Balance + NEW.Amount`?**
C11 coi sổ giao dịch là **nguồn sự thật**. Tính bằng SUM thì đúng cho cả INSERT, UPDATE (đổi số tiền, đổi tài khoản) và DELETE, và tự sửa được nếu Balance từng bị lệch. Cái giá là phải đọc toàn bộ giao dịch của một tài khoản, nhưng index `idx_txn_account_created` giúp việc đó nhanh.

**34. ⚠️ (B) Trigger trên ORDER_REQUEST lại UPDATE bảng ORDER. MySQL có cấm không?**
MySQL chỉ cấm trigger sửa **chính bảng đang kích hoạt nó** (ORDER_REQUEST). Sửa bảng khác (ORDER, TRANSACTION, CUSTOMER) thì được.

**35. 🔍 (B) Ghi giao dịch EARNING cho khách hàng, hoặc COD sai số tiền, thì sao?**
Bị chặn bởi trigger §1.1 C11: `[C11_Ledger] …`. PAYMENT/REFUND phải thuộc khách của đơn; EARNING/COMMISSION/COD phải thuộc tài xế của đơn; COD phải đúng điểm giao SUCCESS và đúng số tiền COD.

**36. ⚠️ (B) Tài xế nộp COD (−COD vào ví tài xế), vậy tiền COD đến tay người gửi bằng cách nào?**
Theo A1 (C11), COD là tiền **tài xế nợ nền tảng**. Việc nền tảng chuyển lại cho người gửi nằm ngoài phạm vi hệ thống (không có loại giao dịch cho việc này). Trả lời thẳng là ngoài phạm vi.

---

## 2.3 Hai procedure truy vấn

**37. (D) `sp_Order_SearchDetailed` join những bảng nào? Tham số nào nằm ở WHERE?**
`ORDER ⋈ CUSTOMER ⋈ ACCOUNT (khách) ⋈ SERVICE ⋈ CITY ⟕ ACCOUNT (tài xế)`. Phải là LEFT JOIN cho tài xế vì đơn chưa có tài xế. WHERE gồm: thành phố, trạng thái, hình thức thanh toán, SĐT khách (LIKE), từ ngày, đến ngày. Tham số nào NULL thì bỏ qua lọc đó (`p IS NULL OR …`). ORDER BY động bằng `CASE`.

**38. ⚠️ (D) Tại sao phải escape `%` và `_` trong từ khoá SĐT?**
Trong LIKE, `%` và `_` là ký tự đại diện. Người dùng gõ `_` sẽ khớp mọi ký tự. Escape giúp tìm đúng chuỗi đã gõ.

**39. ⚠️ (D, E) Lọc ngày viết `CreatedAt < p_ToDate + INTERVAL 1 DAY`, sao không dùng `DATE(CreatedAt) <= p_ToDate`?**
`CreatedAt` là DATETIME. Viết `< ngày + 1` thì lấy trọn cả ngày cuối, và **vẫn dùng được index** trên cột đó. Bọc cột trong `DATE()` thì MySQL không dùng index được.

**40. (E) KPI: khác nhau giữa WHERE và HAVING ở đây?**
WHERE lọc **từng đơn** trước khi gom nhóm (đơn COMPLETED, trong kỳ, đúng thành phố). HAVING lọc **từng nhóm dịch vụ** sau khi gom (số đơn ≥ min, doanh thu ≥ min). "Số đơn" chỉ có sau `GROUP BY`, nên điều kiện đó phải nằm ở HAVING.

**41. ⚠️ (E) LEFT JOIN TRANSACTION (hoa hồng) có làm `SUM(TotalFee)` bị đếm trùng không?**
Không. Mỗi đơn có **tối đa một** dòng COMMISSION, và điều này được **DB bảo đảm** bằng khoá `UNIQUE uk_txn_order_type ((CASE WHEN TxnType <> 'COD' THEN OrderID END), TxnType)`. Nói theo FD: `(OrderID, 'COMMISSION') → TxnID`, nên join theo cặp đó ra tối đa một dòng cho mỗi đơn. Dùng LEFT JOIN vì đơn có hoa hồng bằng 0 thì không có dòng COMMISSION nào.

**42. (D, E) Hai procedure có bị phạt "logic gần giống nhau" không?**
Không. Một cái là danh sách chi tiết có lọc và sắp xếp, cái kia là thống kê gom nhóm có HAVING; bảng, mục đích và màn hình đều khác nhau.

---

## 2.4 Hai function

**43. (E) `fn_CalculateDriverNetSettlement` duyệt cursor qua cái gì? Trả về gì?**
Duyệt các đơn **COMPLETED** của tài xế trong kỳ. Với mỗi đơn: cộng phí; lấy hoa hồng từ giao dịch COMMISSION (không có thì tính theo tỷ lệ); IF đơn BALANCE thì cộng tiền thu về ví, ngược lại tính là tiền mặt đã cầm; cộng COD ở các điểm giao SUCCESS. Kết quả: `ví thay đổi = tiền thu về ví − hoa hồng − COD`.

**44. ⚠️ (E, C) Cursor dùng `CONTINUE HANDLER FOR NOT FOUND`. Các câu `SELECT … INTO` bên trong vòng lặp có làm vòng lặp dừng sớm không?**
Không, vì các câu đó là **hàm gom nhóm** (`SUM`), luôn trả về đúng 1 dòng (có thể là NULL), nên không bao giờ phát NOT FOUND. Nếu là `SELECT x INTO v … WHERE` không có dòng nào thì sẽ bật cờ `v_done` và vòng lặp **thoát sớm**. Đây là lỗi kinh điển.

**45. (E, C) Sao function trả về chuỗi `[Settlement_Input] …` khi input sai, thay vì SIGNAL?**
Function được gọi trong `SELECT`. Trả về chuỗi bắt đầu bằng `[` giúp màn hình hiện lỗi gọn mà không làm hỏng câu truy vấn. Cách nào cũng thoả yêu cầu "kiểm tra đầu vào".

**46. (C) `fn_EvaluateFleetCompliance` tính điểm thế nào?**
Cursor duyệt **mọi giấy tờ của mọi xe** thuộc chủ đó (LEFT JOIN để đếm cả xe chưa có giấy tờ). IF/ELSEIF theo số ngày còn lại: <7 là URGENT, ≤14 là ALARM, ≤30 là REMINDER, còn lại OK (đúng ngưỡng C9). `Điểm = 100 − 5·REMINDER − 15·ALARM − 25·URGENT`. Có URGENT thì DISPATCH=BLOCKED.

**47. (C, E) Vì sao khai báo `NOT DETERMINISTIC READS SQL DATA`?**
Kết quả phụ thuộc dữ liệu trong bảng (cùng input có thể ra kết quả khác sau khi dữ liệu đổi), và function chỉ **đọc**, không ghi. Khai báo đúng thì MySQL (đặc biệt khi bật binary log) chấp nhận và tối ưu cho đúng.

---

## Phần 3: Ứng dụng

**48. (D) App kết nối DB và gọi procedure thế nào?**
Dùng `mysql-connector-python`. `cursor.callproc(...)` cho procedure, `SELECT fn(...)` cho function, tham số được bind (không ghép chuỗi). Chân trang in đúng câu `CALL` đã gửi, để chứng minh app thật sự kết nối DB.

**49. (A) Mọi thêm/sửa/xoá đều qua procedure §2.1?**
Đúng. Code Python không có câu `INSERT/UPDATE/DELETE` nào. Nạp ví và đổi ONLINE/OFFLINE cũng là procedure (không phải bảng ORDER).

**50. (D) Lỗi trên màn hình lấy từ đâu?**
Nguyên văn `MESSAGE_TEXT` của `SIGNAL` trong MySQL, được app bắt (`DBError`) rồi hiện ra. Vì vậy thông điệp cụ thể như đề yêu cầu, ví dụ `[C7_Cancel] Customer #1 cannot cancel order #110: the trip is already IN_PROCESS.`

**51. (D) Khách chỉ thấy đơn của mình bằng cách nào?**
Trang danh sách truyền SĐT của chính khách vào tham số lọc của `sp_Order_SearchDetailed` (SĐT là UNIQUE). Trang chi tiết kiểm tra chủ đơn. Kể cả khi vượt qua giao diện, procedure vẫn kiểm tra actor (câu 23).

---

## Câu hỏi tổng hợp / bắt bẻ

**52. 🔍 Nếu thầy mở Workbench gõ một câu sai luật bất kỳ, cái gì chặn?**

| Câu lệnh thử | Bị chặn bởi |
|---|---|
| `UPDATE ACCOUNT SET PhoneNumber='123' …` | CHECK `chk_account_phone` |
| `INSERT INTO ORDER_REQUEST VALUES (102,'EXPRESS',2)` | trigger §2.2.2 (C5) |
| `UPDATE \`ORDER\` SET DriverID=9, Status='ACCEPTED', AcceptedAt=NOW() WHERE OrderID=102` | trigger C8 |
| `INSERT INTO CUSTOMER (AccountID) VALUES (6)` | trigger §1.1 (rời nhau) |
| `UPDATE \`ORDER\` SET Weight=6 WHERE OrderID=105` (đơn đã xong) | trigger §1.1 C6 |
| `INSERT INTO TRANSACTION … ('EARNING', 1000, NOW(), 1, 105)` | trigger §1.1 C11 |
| `UPDATE DRIVER SET VerifiedBy=12, VerifiedAt=NOW() WHERE AccountID=8` | trigger §1.1 C12 |
| `UPDATE SERVICE_REQUEST SET MaxInput=3 WHERE RequestCode='EXPRESS' …` | trigger §1.1 C5 (yêu cầu có/không thì MaxInput = 1) |
| `UPDATE \`ORDER\` SET Status='COMPLETED', … WHERE OrderID=102` (đang ASSIGNING) | trigger `trg_Order_BeforeUpdate_Lifecycle` (C6) |
| `UPDATE PATH_POINT SET PointStatus='FAILED' WHERE OrderID=105 AND SeqNo=1` | trigger `trg_PathPoint_BeforeUpdate_MarkOnce` (C6) |
| `INSERT INTO TRANSACTION … ('PAYMENT', -1000, NOW(), 1, 105)` (đơn đã có PAYMENT) | `UNIQUE uk_txn_order_type` (lỗi `Duplicate entry`) |

Tất cả nằm sẵn trong `tests/`, chạy `./tests/run_all.sh` là thấy PASS.

**53. Ràng buộc nào của A1 *chưa* được DB tự bảo đảm? (Trả lời thật, đừng chối.)**
- SeqNo liên tiếp khi INSERT tay (câu 8);
- "toàn phần" của phân loại tài khoản (câu 6);
- tự chuyển IDLE→ASSIGNING và tự huỷ khi quá hạn (câu 9, cần EVENT).

(Điểm giao chỉ đổi trạng thái một lần và ảnh chỉ gắn vào điểm đã đánh dấu **đã có trigger** từ lần rà soát cuối: `trg_PathPoint_BeforeUpdate_MarkOnce`, `trg_ProofPhoto_BeforeInsert_Marked`.)

Mọi luồng của app đều đi qua procedure nên các quy tắc này vẫn được giữ trong thực tế.

**54. Nếu được làm thêm, nhóm sẽ cải thiện gì?**
MySQL EVENT cho đơn hẹn giờ và huỷ tự động; geocoding thật qua API bản đồ; màn hình đánh dấu từng điểm giao SUCCESS/FAILED (hiện "Complete" đánh dấu tất cả là SUCCESS, một đơn giản hoá cho demo).
