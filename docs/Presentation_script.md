# Kịch bản thuyết trình A2 (≈ 24 phút)

> Tài liệu nội bộ của nhóm (thư mục `docs/` sẽ bị xoá trước khi nộp). Slide: `presentation/slides.pdf` (build lại: `cd presentation && xelatex slides && xelatex slides`). Demo: [Live_script.md](Live_script.md). FD: [FD_analysis.md](FD_analysis.md). Câu hỏi: [Question.md](Question.md).

**Cách dùng tài liệu này**

- Slide chỉ có ý chính. Mọi chi tiết nằm trong lời nói dưới đây. Slide **không** ghi tên người nói; phân công chỉ có ở đây.
- Mỗi slide có hai phần:
  - **Gợi ý (VI):** những ý phải nói, để nhớ nhanh.
  - **Script (EN):** lời nói đầy đủ bằng tiếng Anh, đọc thành tiếng khoảng 2–3 lần là thuộc.
- Không cần đọc thuộc từng chữ. Chỉ cần đúng ý, đúng tên đối tượng và đúng mã lỗi (`sp_Order_Create`, `[C8_Eligibility]`).
- Câu **in đậm cuối mỗi phần** là câu chuyển lời cho người kế tiếp.

## 0. Khung thời gian

| Phần | Slide | Người | Thời gian |
|---|---|---|---|
| Mở đầu, ôn lại A1, lược đồ | 1–5 | B | 2'30 |
| Functional dependency, ràng buộc | 6–12 | D | 4'30 |
| Dữ liệu mẫu | 13 | B | 0'30 |
| §2.1 Procedure trên ORDER | 14–15 | A | 1'30 |
| §2.2.1 Trigger C8 | 16 | C | 1' |
| §2.2.2 Chuỗi dẫn xuất | 17 | B | 1' |
| §2.3.1 Tìm kiếm | 18 | D | 0'45 |
| §2.3.2 KPI, §2.4.1 Quyết toán | 19–20 | E | 1'30 |
| §2.4.2 Đội xe | 21 | C | 0'45 |
| §3 Màn hình (lướt, sẽ demo) | 22–23 | A, D + E | 0'30 |
| **Demo trực tiếp** | 24 | A → B → C → A → D → E | 9' |
| Tổng kết, hỏi đáp | 25–26 | E | 0'30 + hỏi đáp |

**Tổng ≈ 24 phút.** Nếu thầy giới hạn 20 phút:

- slide 4 (EERD) chỉ nói một câu;
- slide 22–23 bỏ qua (sẽ thấy trong demo);
- demo chỉ chạy các bước ★ (mục 3).

**Phụ lục chỉ mở khi thầy hỏi:**

| Slide | Nội dung |
|---|---|
| 27–28 | Bảng FD đầy đủ 23 quan hệ |
| 29 | Luật A1 C1–C13 được cài ở đâu |
| 30–31 | Ảnh dự phòng khi demo lỗi |

**Khi thầy hỏi giữa chừng:**

- Người đang nói trả lời.
- Không chắc thì chuyển cho người phụ trách (cột "Ai" trong Question.md), nhưng **phải thử trả lời trước**: đề trừ điểm thành viên không hiểu phần của bạn.

---

## 1. Lời nói theo từng slide

### Slide 1 · Title · B · 20"

**Gợi ý (VI)**
- Chào thầy, giới thiệu tên đề tài: Ahamove, nền tảng giao hàng nhiều thành phố.
- A2 = cài đặt thiết kế A1 trên MySQL 8, kèm web app gọi thẳng procedure.
- Nói rõ cách trình bày: slide trước, demo sau, mỗi người tự trình bày và tự demo phần mình.

**Script (EN)**
> Good morning. We are presenting Assignment 2 of our Ahamove project, a multi-city delivery platform. In Assignment 1 we designed the database; in Assignment 2 we implemented that design in MySQL 8 and built a small web application on top of it. We will first walk through the slides, and then each of us will demo the objects we wrote ourselves.

### Slide 2 · Outline · B · 15"

**Gợi ý (VI)**
- Đọc 4 phần. Nhấn mạnh phần 2 (FD) vì đây là trọng tâm.

**Script (EN)**
> The talk has four parts. First, how the A1 design became MySQL tables. Second, the functional dependencies and normal forms of those tables, which is the core of our analysis. Third, the SQL objects required by the specification: procedures, triggers and functions. And finally the application and the live demo.

### Slide 3 · A1 recap · B · 40"

**Gợi ý (VI)**
- Kể 5 nhóm dữ liệu, mỗi nhóm một câu.
- Ảnh bên phải: hệ thống thật đã khảo sát ở A1 (danh sách đơn của đối tác, luồng nhận đơn của tài xế).
- Kết quả A1: EERD → 23 quan hệ, luật C1–C13. Các mã C1–C13 sẽ được nhắc suốt bài.

**Script (EN)**
> As a reminder of what we modelled: there are four kinds of users, namely customers, drivers, staff, and partner businesses with their own sub-accounts. Services are defined per city and per vehicle group, each with its own tariff and limits. An order has one pick-up point and one or more drop-off points. Drivers use vehicles, and each vehicle has papers that expire. And all money moves through one wallet ledger.
>
> On the right are screens from the real Ahamove system we studied in A1. The output of A1 was an EERD that maps to 23 relations, plus thirteen groups of business rules, C1 to C13. We will refer to those rule codes throughout the talk, because every error message in our database starts with one.

### Slide 4 · A1 EERD · B · 30"

**Gợi ý (VI)**
- Không đọc hết. Chỉ ba chỗ:
  - chuyên biệt hoá ACCOUNT (disjoint);
  - category OWNER (chủ xe là tài xế hoặc đối tác);
  - quan hệ ba ngôi OPERATES (tài xế – dịch vụ – xe), sẽ quay lại ở phần FD.

**Script (EN)**
> This is our EERD from Assignment 1. I will point out only three parts. ACCOUNT has a disjoint specialization into customer, driver and staff. OWNER is a category: a vehicle owner is either a driver or a partner. And OPERATES is a ternary relationship between a driver, a service and a vehicle. We will come back to OPERATES in the functional dependency section.

### Slide 5 · Relational schema → MySQL · B · 45"

**Gợi ý (VI)**
- A2 cài **đúng** 23 quan hệ của mapping A1: cùng thuộc tính, khoá chính, khoá ngoại.
- Thuộc tính dẫn xuất:
  - TotalFee **lưu**: là đối tượng §2.2.2, trigger giữ đúng;
  - AvgRating **lưu**: cập nhật khi đánh giá, đơn đã đánh giá không đổi;
  - AlertLevel **không lưu**: phụ thuộc ngày hôm nay, cột sẽ tự sai dù không ai sửa.
- Đọc nhanh các con số.

**Script (EN)**
> On the left is the relational schema from A1. In A2 we implemented it one-to-one: the same 23 relations, the same attributes, primary keys and foreign keys.
>
> The EERD had three derived attributes, and we made a deliberate choice for each. TotalFee of an order is stored, and it is our derived attribute for section 2.2.2, kept correct by triggers. A driver's AvgRating is also stored, because it only changes when an order is rated. But the AlertLevel of a vehicle paper is not stored: it depends on today's date, so a stored value would become wrong without anyone updating the row. We compute it in a function instead.
>
> In numbers, the database has 23 tables, 35 foreign keys, 65 CHECK constraints, 30 triggers, 24 procedures and 5 functions.

**→ "The most important part of section 1.1 is the functional dependency analysis. [D] will present it."**

### Slide 6 · FD method · D · 50"

**Gợi ý (VI)**
- Ý chính: **FD đến từ luật nghiệp vụ**, không phải từ dữ liệu đang có.
- Bao đóng X⁺ (dùng luật Armstrong) để tìm khoá dự tuyển.
- Định nghĩa BCNF. Nếu thầy hỏi thêm:
  - 3NF: hoặc vế phải là thuộc tính khoá;
  - 2NF: không phụ thuộc vào một phần khoá.
- 4 bước áp dụng cho cả 23 bảng.
- Kết quả trong khung: 21 BCNF; ORDER, CUSTOMER 2NF **có chủ ý**.

**Script (EN)**
> A functional dependency X → Y says that any two rows that agree on X must agree on Y. The important word is "must": an FD comes from a business rule, not from whatever data we happen to have. To find the keys we compute closures with Armstrong's rules: a set of attributes is a candidate key when its closure is the whole relation and no smaller subset has that property. A relation is in BCNF when the left side of every non-trivial FD is a superkey.
>
> We applied four steps to all 23 relations. First, list the FDs implied by the A1 rules C1 to C13. Second, find all candidate keys. Third, declare one as the primary key and every other one as UNIQUE. Fourth, for any FD whose left side is not a key, either decompose, or keep it on purpose and guard it.
>
> The result: 21 relations are in BCNF. ORDER and CUSTOMER are in 2NF by design, and I will show why.

### Slide 7 · Example: OPERATION · D · 45"

**Gợi ý (VI)**
- Đây là FD duy nhất A1 viết ra: VEHICLE ở phía "1" của quan hệ ba ngôi OPERATES.
- Đọc FD trong khung.
- Phản ví dụ: PlateNumber ↛ DriverID (xe tải của đối tác có nhiều tài xế).
- Bao đóng: ba thuộc tính cho ra cả bảng; bỏ một cái thì không được. Vậy đây là khoá duy nhất → BCNF.
- Nối sang C8: trigger dựa vào khoá này để tìm đúng một xe.

**Script (EN)**
> Here is the FD we stated in A1. In the ternary relationship OPERATES, VEHICLE is on the "one" side: for one service, a driver uses exactly one vehicle. So DriverID, CityID and GroupCode together determine PlateNumber, and also the activation time and status.
>
> Note what is not an FD: PlateNumber does not determine DriverID, because a partner's truck can be driven by several drivers.
>
> The closure of {DriverID, CityID, GroupCode} is the whole relation, and if we drop any of the three it is not. So this is the only candidate key, the only determinant is that key, and OPERATION is in BCNF. In the code it is simply the primary key. The C8 trigger later relies on this key to find exactly one vehicle to check.

### Slide 8 · Example: several candidate keys · D · 40"

**Gợi ý (VI)**
- ACCOUNT có 3 khoá dự tuyển: AccountID, PhoneNumber, Email (A1: SĐT và email là duy nhất).
- Chứng minh nhanh: {PhoneNumber}⁺ chứa AccountID, mà AccountID xác định cả bảng.
- PK là AccountID vì SĐT đổi được; nếu dùng SĐT làm PK thì phải sửa cả lịch sử đơn.
- Khoá còn lại → UNIQUE. Thiếu UNIQUE là phá FD.
- Năm bảng khác cùng dạng.

**Script (EN)**
> A relation can have more than one candidate key. In ACCOUNT, A1 says the phone number and the email are both unique, so PhoneNumber determines AccountID, and Email determines AccountID. Since AccountID determines everything, the closure of PhoneNumber is the whole relation, and the same for Email. That gives three candidate keys, and every determinant is a key, so ACCOUNT is in BCNF.
>
> We chose AccountID as the primary key because a phone number can change, and a primary key that changes would have to be rewritten in the whole order history. The other two keys are declared UNIQUE. Without that UNIQUE, two accounts could share a phone number, which would break the FD. VEHICLE, PARTNER, DRIVER, CITY and PATH_POINT follow the same pattern.

### Slide 9 · Normal forms · D · 30"

**Gợi ý (VI)**
- Đọc theo từng nhóm hàng: nhiều khoá / một khoá / toàn khoá / TRANSACTION.
- TRANSACTION: ngoài TxnID còn 2 **khoá có điều kiện**: (OrderID, SeqNo) cho dòng COD, (OrderID, TxnType) cho PAYMENT / REFUND / COMMISSION / EARNING.
- Dòng tô màu: ORDER, CUSTOMER 2NF, slide sau giải thích.
- Không có phụ thuộc một phần khoá → mọi bảng ít nhất 2NF.

**Script (EN)**
> This is the verdict for all 23 relations. Six relations have several candidate keys, all declared. Eleven have a single key. Three are all-key relations, which come from multivalued attributes like staff permissions. TRANSACTION is interesting: besides TxnID it has two conditional keys. For COD rows, OrderID and SeqNo identify the row; for payment, refund, commission and earning rows, OrderID and TxnType do. We enforce both as UNIQUE indexes.
>
> There is no partial dependency anywhere, because every composite key belongs to a weak entity or a many-to-many relationship. The two highlighted relations, ORDER and CUSTOMER, stay in 2NF, and that is the next slide.

### Slide 10 · Non-key FDs kept on purpose · D · 50"

**Gợi ý (VI)**
- Mỗi dòng nói theo mẫu "giữ vì… / canh bằng…":
  1. fees → TotalFee: đề §2.2.2 cần thuộc tính dẫn xuất được lưu; canh bằng **CHECK cùng dòng**, nên không thể lệch.
  2. CancelledBy → CancelledByType: SYSTEM huỷ thì CancelledBy là NULL nên vẫn cần cột loại; canh bằng trigger đọc ACCOUNT (`_assert_canceller`).
  3. ParentID → PartnerID: tài khoản gốc không có cha nhưng vẫn cần PartnerID (và khoá ngoại tới PARTNER_ROLE); canh bằng trigger C10.
- Quy tắc: cùng dòng → CHECK; khác dòng hoặc khác bảng → trigger (MySQL cấm subquery trong CHECK).
- Câu chốt: tách bảng không làm luật biến mất, nó quay lại thành join.

**Script (EN)**
> These are the three FDs whose left side is not a key. We keep each one on purpose, and each one is guarded.
>
> First, in ORDER, the four fee columns determine TotalFee. We keep TotalFee because it is the stored derived attribute that section 2.2.2 asks for. It is guarded by the CHECK constraint shown here, in the same row, so the two can never disagree.
>
> Second, CancelledBy determines CancelledByType. We keep the type because a cancellation by the SYSTEM has no account, so CancelledBy is NULL, and the type is the only thing that records it. The guard needs to read ACCOUNT, so it is a trigger.
>
> Third, in CUSTOMER, ParentID determines PartnerID: a child account belongs to its parent's partner. A root account has no parent but still needs PartnerID, so we keep it, and a C10 trigger checks it against the parent row.
>
> The rule is simple: if the guard reads only the same row, it is a CHECK; if it reads other rows or tables, it must be a trigger. Decomposing would not remove these rules; they would come back as joins and cross-table checks.

### Slide 11 · Looks like an FD, but is not · D · 40"

**Gợi ý (VI)**
- DistanceFee, Discount: **ảnh chụp** lúc tạo đơn (C4); bảng giá và khuyến mãi đổi thì đơn cũ không đổi.
- Address → Lat, Lng: địa chỉ là chữ tự do, toạ độ lấy một lần.
- GroupCode → RequiredVehicleType: đúng trong dữ liệu hiện tại, nhưng không luật nào bắt buộc → không phải FD → SERVICE không vi phạm 2NF.
- ExpiryDate → AlertLevel: còn phụ thuộc ngày hôm nay → bỏ cột.
- Nếu thầy hỏi Balance: AccountID → SUM(ledger) đúng nhưng qua hai bảng; trigger §2.2.2 giữ.
- Câu chốt trong khung.

**Script (EN)**
> Just as important is what we did not treat as an FD. The distance fee and the discount look derivable from the tariff and the promotion. But tariffs and promotions change, and rule C4 says an order keeps the price it was created with. So they are snapshots, not redundancy. An address does not determine coordinates: it is free text, and coordinates are captured once. In the current data, each group code has one vehicle type, but no rule requires it; a city could run express deliveries on vans. So it is not an FD, and SERVICE does not violate 2NF. And the alert level of a paper depends on today's date as well as the expiry date, so we dropped that column.
>
> In short: an FD is a business rule. Being equal in the sample data is not enough.

### Slide 12 · Enforcing constraints · D · 45"

**Gợi ý (VI)**
- Trả lời câu đề: "constraints that can be enforced in table creation should not be implemented using triggers".
- Bốn tầng: một dòng → CHECK (65 cái); khoá → PK/UNIQUE; khoá có điều kiện → UNIQUE trên biểu thức; khác dòng/bảng → trigger.
- Giải thích code: CASE trả DriverID khi đơn đang hoạt động, ngược lại NULL; UNIQUE bỏ qua NULL → mỗi tài xế tối đa một đơn đang chạy.
- Nếu thầy hỏi: test `tests/test_1_1_a1_rules.sql`, 25 ca, đều PASS.

**Script (EN)**
> The specification says constraints that can be declared in the table must not be triggers, so we used four levels. A rule about one row is a CHECK; we have 65. Keys become PRIMARY KEY or UNIQUE. Conditional keys become UNIQUE indexes on an expression. Only rules that read other rows or other tables become triggers, because MySQL does not allow subqueries in a CHECK.
>
> Here is a conditional key. Rule C8 says a driver can hold only one active order. The CASE expression returns the DriverID when the order is ACCEPTED or IN_PROCESS, and NULL otherwise. A UNIQUE index ignores NULLs, so only active orders compete, and a second active order for the same driver is rejected by the index itself, with no trigger.

**→ "To show all these rules in action we need good data. [B], the sample data."**

### Slide 13 · Sample data · B · 30"

**Gợi ý (VI)**
- Mỗi bảng 5–31 dòng, nạp khi **bật** FK và CHECK, nên mọi dòng hợp lệ.
- Đơn 101–109 có đủ mọi trạng thái → bấm được mọi nút.
- "Mỗi lỗi có một diễn viên": khách 2 ví ít; tài xế 7 bận, 8 chưa xác minh, 9 bảo hiểm hết hạn; nhân viên 12 không có quyền huỷ.

**Script (EN)**
> Every table has between five and thirty-one rows, loaded with foreign key checks and every CHECK constraint switched on, so every row is valid. Orders 101 to 109 cover every status, so every button in the application can be shown. And every error has an actor: customer number 2 has a low wallet, drivers 7, 8 and 9 are busy, not verified, and have expired insurance, and staff member 12 has no permission to cancel. You will meet all of them in the demo.

**→ "The table we chose for section 2.1 is ORDER. [A]."**

### Slide 14 · §2.1 Insert · A · 50"

**Gợi ý (VI)**
- Một lời gọi ghi đơn, các điểm và dòng thanh toán trong **một giao dịch**.
- Đọc danh sách kiểm tra theo mã luật: C1, C2, C3, C6, C13, rồi C4 tính phí.
- Chỉ code:
  - khối C1: kiểm tra số điểm giao, báo lỗi bằng `_raise` (SIGNAL 45000);
  - khối phí: phí quãng đường + phí điểm dừng − giảm giá; trả bằng ví thì kiểm tra ví.
- Thông báo lỗi có mã và giải thích, ví dụ `[C1_Route] Service SGN/BIKE allows 1 to 3 drop-offs; got 4.`

**Script (EN)**
> Insert is done by sp_Order_Create. One call writes the order, its path points and its payment, in one transaction. Before writing anything, it checks the rules in order: C1, the route has between one and MaxStops drop-offs; C2, cash on delivery is within the service limit; C3, a wallet payment is covered by the wallet; C6, a scheduled pick-up is at least fifteen minutes ahead; and C13, the promotion is valid today. Then C4 computes the fee.
>
> On the right, the first block is the C1 check. Every error is raised with SIGNAL SQLSTATE 45000 and a message that starts with the rule code and explains the problem, for example: "Service SGN/BIKE allows 1 to 3 drop-offs; got 4." The second block is the fee: distance fee plus stop fee minus the discount, and for a wallet payment we check the balance before inserting.

### Slide 15 · §2.1 Update and delete · A · 45"

**Gợi ý (VI)**
- Hai procedure sửa vì hai loại thay đổi có luật khác nhau:
  - UpdateDetails: chỉ khi IDLE/ASSIGNING (C4: phí khoá khi tài xế nhận), kiểm tra lại C5, C6, C13, ví;
  - UpdateLifecycle: 6 hành động, mỗi lần một hành động, kèm người thực hiện.
- Trigger Lifecycle: chỉ chuyển trạng thái hợp lệ, đơn đã đóng là lịch sử, đánh giá một lần.
- **Xoá** (đề yêu cầu giải thích rõ):
  - mục đích: xoá đơn đặt nhầm để không làm bẩn tìm kiếm, KPI, sổ giao dịch;
  - khi được xoá: IDLE/ASSIGNING và WithdrawCount = 0, do chính khách hàng hoặc nhân viên có SUPERVISE_ORDER;
  - xoá PAYMENT trước, trigger §2.2.2 trả tiền về ví; điểm, món hàng, yêu cầu cascade;
  - còn lại: `[Delete_Blocked]`, vì đơn là lịch sử (đánh giá, hoa hồng, hoàn tiền) → dùng Cancel.

**Script (EN)**
> We split update into two procedures, because the two kinds of change follow different rules. sp_Order_UpdateDetails changes the weight, promotion, pick-up time and special requests, but only before a driver accepts, because rule C4 freezes the fee at that point. sp_Order_UpdateLifecycle performs one action per call: assign, withdraw, start, complete, cancel or rate, together with who performs it. A trigger behind it allows only legal status changes, so even a direct UPDATE cannot skip a step.
>
> For delete, the specification asks us to justify the policy. The purpose is to remove a booking made by mistake, so it does not pollute searches, reports or the ledger. It is allowed only for a draft that no driver has ever accepted, by its own customer or by a supervisor. The payment is deleted first, so the wallet trigger refunds the money. Any other order is history: it may have a rating, a commission or a refund. So the procedure refuses with Delete_Blocked, and the user should cancel instead, which keeps the row.

**→ "When a driver accepts an order, the C8 trigger runs. [C]."**

### Slide 16 · §2.2.1 Trigger C8 · C · 60"

**Gợi ý (VI)**
- Đọc luật C8 (cột trái, 4 dòng).
- **Liệt kê DML có thể vi phạm** (đề hỏi đúng ý này):
  - INSERT ORDER đã ở trạng thái ACCEPTED/IN_PROCESS;
  - UPDATE ORDER đổi tài xế, trạng thái, kg hoặc dịch vụ;
  - UPDATE OPERATION đổi xe; DELETE OPERATION khi đang có đơn.
- Vì sao trigger:
  - không phải CHECK vì đọc 8 bảng;
  - không chỉ trong procedure vì phải chặn cả UPDATE gõ tay trong Workbench.
- Code: chỉ kiểm tra khi có lượt gán mới hoặc khi đổi kg/dịch vụ. Toàn bộ kiểm tra nằm trong `_assert_driver_eligibility`.
- Nối FD: khoá OPERATION cho đúng một xe; `uk_order_one_active_per_driver` lo phần "đang rảnh".

**Script (EN)**
> Rule C8 from A1 says a driver can hold an order only if the account is active, verified and online and has no other active order; the driver operates the order's service; the vehicle has the right type, enough capacity and no expired paper; and the wallet can absorb the cash on delivery plus the commission.
>
> The specification asks which statements can break the rule. Inserting an order that is already accepted; updating an order's driver, status, weight or service; changing the vehicle of an operation; and deleting an operation that an active order depends on. We put triggers on all of them. It cannot be a CHECK because it reads eight tables, and it is not only in the procedure because it must also stop an UPDATE typed directly in Workbench.
>
> In the code, the trigger checks only when there is a new assignment, or when the weight or the service changes for an order that already has a driver. The checks themselves are in one helper, _assert_driver_eligibility, which is shared by the insert and update triggers. Thanks to the OPERATION key, it finds exactly one vehicle to check.

**→ "Now the second trigger task, the derived attributes. [B]."**

### Slide 17 · §2.2.2 Derived attributes · B · 60"

**Gợi ý (VI)**
- Đi theo sơ đồ từ trên xuống:
  1. đổi ORDER_REQUEST;
  2. B tính RequestFee = Σ giá × số lượng (giá lấy từ SERVICE_REQUEST), rồi Discount, TotalFee;
  3. B sửa dòng PAYMENT = −TotalFee;
  4. trigger trên TRANSACTION → A tính Balance = Σ sổ giao dịch, kiểm tra ≥ −CreditLimit.
- Câu của đề: "B phải tính trước A". Ở đây A đọc PAYMENT do B vừa ghi, không bao giờ đọc TotalFee cũ.
- Nhánh trái: nạp tiền, hoàn thành, hoàn tiền cũng đi thẳng vào A.
- Trên đường đi còn kiểm tra C3 ví, C4 khoá phí, C5 giới hạn yêu cầu.

**Script (EN)**
> For derived attributes we built a chain of two, following the specification: when attribute A depends on derived attribute B, B must be computed first.
>
> Follow the diagram from the top. When a special request of an order is inserted, changed or deleted, an AFTER trigger on ORDER_REQUEST computes B: the request fee, as the sum of price times quantity, with the price read from the service, then the discount and the total fee. It then writes the order's payment row, with an amount equal to minus the total fee. That write fires the trigger on TRANSACTION, which computes A: the customer's balance, as the sum of the ledger, and checks it does not go below the credit limit. So A always reads the payment that B has just written, never an old total.
>
> On the left, other ledger changes such as top-ups, completions and refunds go straight to A. Along the way the chain also enforces C3, the wallet; C4, fees frozen after acceptance; and C5, the request limits.

**→ "With data in place, we can query it. [D], the search procedure."**

### Slide 18 · §2.3.1 Search · D · 45"

**Gợi ý (VI)**
- 5 bảng: ORDER, CUSTOMER, ACCOUNT (2 lần), SERVICE, CITY.
- 7 tham số, đều tuỳ chọn: thành phố, trạng thái, phương thức trả, SĐT, từ ngày, đến ngày, kiểu sắp xếp.
- Dạng `(p IS NULL OR …)`: bỏ trống là không lọc.
- Kiểm tra đầu vào: `[Search_Input]` khi từ ngày > đến ngày; escape `%` và `_` trong ô SĐT.
- Lập luận FD: mọi join đi từ khoá ngoại tới khoá → mỗi đơn đúng một dòng; LEFT JOIN giữ đơn chưa có tài xế.

**Script (EN)**
> The first query procedure, sp_Order_SearchDetailed, powers the Orders screen. It joins five tables to show each order with its customer, service, city and driver. It takes seven parameters, all optional: city, status, payment method, part of the phone number, a date range, and the sort order. Each filter has the form "parameter is null, or the condition holds", so an empty box means no filter. The procedure rejects a start date after the end date, and escapes percent and underscore typed in the phone box.
>
> Why is each order shown exactly once? Because every join goes from a foreign key to a key of the other table, so it can match at most one row. The LEFT JOIN keeps orders that have no driver yet.

**→ "The second query aggregates. [E]."**

### Slide 19 · §2.3.2 KPI · E · 45"

**Gợi ý (VI)**
- 4 bảng; COUNT, COUNT DISTINCT, SUM, AVG; WHERE, GROUP BY, HAVING, ORDER BY.
- Tham số: thành phố, khoảng ngày, số đơn tối thiểu, doanh thu tối thiểu; kiểm tra `[KPI_Input]`.
- WHERE lọc từng đơn (đã hoàn thành, trong kỳ); HAVING lọc từng nhóm dịch vụ.
- Hai lập luận FD:
  - CityID → CityName, (CityID, GroupCode) → SvcName, nên thêm tên vào GROUP BY không tách nhóm (ONLY_FULL_GROUP_BY chấp nhận);
  - khoá `uk_txn_order_type`: mỗi đơn tối đa một dòng COMMISSION → LEFT JOIN không nhân đôi SUM(TotalFee).
- Hoa hồng lấy từ sổ giao dịch, không tính lại theo tỉ lệ hiện tại.

**Script (EN)**
> sp_Service_RevenueAndDriverKPI reports, for each service, the number of completed orders, the number of active drivers, gross revenue, platform commission, average order value and average rating. The WHERE clause filters single orders: completed, in the chosen period and city. GROUP BY forms one group per service, and HAVING then drops groups below the minimum number of orders or minimum revenue the user enters.
>
> Two points rely on FDs. The city name and service name in GROUP BY do not split any group, because they are determined by the key. And the unique key on order and transaction type guarantees at most one commission row per order, so the LEFT JOIN never counts an order's fee twice. The commission comes from the ledger, not from today's rate, so history stays correct after a tariff change.

### Slide 20 · §2.4.1 Settlement · E · 45"

**Gợi ý (VI)**
- Đủ 4 yêu cầu của đề: cursor, LOOP, IF, câu truy vấn trong vòng lặp; cộng kiểm tra đầu vào.
- Cursor duyệt các đơn đã hoàn thành của tài xế trong kỳ.
- Mỗi đơn: lấy hoa hồng từ sổ giao dịch (không có thì dùng tỉ lệ dịch vụ); IF theo phương thức trả: BALANCE → tiền vào ví, còn lại → tài xế giữ tiền mặt; cộng COD các điểm giao thành công.
- Kiểm tra: thiếu tham số, từ > đến, tài xế không tồn tại → `[Settlement_Input]`.
- Trả về: số đơn, tổng phí, hoa hồng, tiền vào ví, tiền mặt giữ, COD phải nộp, **biến động ví ròng**.
- Sau demo: tài xế 6 có 3 đơn, ròng −144.840 ₫.

**Script (EN)**
> The first function, fn_CalculateDriverNetSettlement, takes a driver and a period. A cursor goes over the driver's completed orders in that period. In the loop, a query reads the commission of that order from the ledger, and falls back to the service rate if there is none. An IF splits by payment method: for a wallet payment the fee goes to the driver's wallet; otherwise the driver keeps the cash. It also adds the cash collected at successful drop-offs, which the driver must hand over.
>
> Inputs are validated: a missing value, a start date after the end date, or an unknown driver raises a Settlement_Input error. The result is a summary ending with the net change of the driver's wallet. After our demo, driver 6 has three orders and a net change of minus 144,840 dong.

**→ "The second function is about vehicles. [C]."**

### Slide 21 · §2.4.2 Fleet compliance · C · 45"

**Gợi ý (VI)**
- Cursor qua mọi giấy tờ của các xe thuộc một chủ xe; LEFT JOIN nên xe không có giấy tờ cũng được đếm (missing).
- Chuỗi IF đúng ngưỡng AlertLevel của A1: < 7 ngày khẩn cấp, ≤ 14 cảnh báo, ≤ 30 nhắc nhở.
- Điểm = 100 − 5·nhắc − 15·cảnh báo − 25·khẩn cấp, tối thiểu 0.
- DISPATCH:
  - BLOCKED nếu có giấy khẩn cấp (kể cả đã hết hạn);
  - UNKNOWN nếu thiếu giấy;
  - còn lại OK.
- Kiểm tra `[Fleet_Input]`: chủ xe dương, ngày hợp lệ, chủ xe tồn tại.
- Nối FD: AlertLevel phụ thuộc ngày tham chiếu nên không lưu; hàm tính cho ngày bất kỳ.
- Ngày 2026-11-05: chủ 1 điểm 100 OK; chủ 4 điểm 75 BLOCKED.

**Script (EN)**
> fn_EvaluateFleetCompliance takes a vehicle owner and a reference date. A cursor goes over every paper of every vehicle the owner has. For each one, the IF chain applies the A1 alert levels: less than seven days left is urgent, up to fourteen is an alarm, up to thirty is a reminder. The score starts at 100 and loses 5, 15 or 25 points per paper at those levels. If any paper is urgent or already expired, dispatch is BLOCKED; if a paper is missing, it is UNKNOWN; otherwise OK.
>
> This is where AlertLevel lives, since it is not a stored column: it is computed for any reference date. On the fifth of November, owner 1 scores 100 and may dispatch, while owner 4 scores 75 and is blocked because of an expired insurance.

**→ "Now the application. [A]."**

### Slide 22 · §3.1 New order, order detail · A · 15"

**Gợi ý (VI)**
- Một câu: mọi thao tác ghi đều gọi procedure §2.1; lỗi DB hiện nguyên văn và form giữ dữ liệu đã nhập.
- Chân mỗi trang in câu `CALL` gửi tới MySQL.

**Script (EN)**
> The New order and Order detail screens do every insert, update and delete through the section 2.1 procedures. Database errors are shown exactly as MySQL returns them, and the form keeps what the user typed. The footer of every page prints the exact CALL statement sent to the database.

### Slide 23 · §3.2 Orders · §3.3 Analytics · D, E · 15"

**Gợi ý (VI)**
- D: Orders gọi §2.3.1; ô lọc là tham số; nút trên mỗi dòng gọi §2.1.
- E: Analytics gọi procedure KPI và hai function.

**Script (EN)**
> (D) The Orders screen calls the search procedure: each filter box is one of its parameters, and the row buttons call the section 2.1 procedures.
>
> (E) The Analytics screen calls the KPI procedure and both functions. We will now show all of them live.

### Slide 24 · Live demo · cả nhóm · 9'

**Gợi ý (VI)**
- Để slide này trên màn hình phụ hoặc chuyển ngay sang trình duyệt.
- Làm theo [Live_script.md](Live_script.md), thứ tự khối: **A (1–2) → B (3–6b) → C (7–9, 20) → A (C6, 10–14) → D (15–19) → E (21–23)**.
- Mỗi bước: nói **đang gọi đối tượng nào**, bấm, rồi **chỉ vào câu `CALL` ở chân trang** hoặc mã lỗi.
- Lời nói cho từng khối ở mục 2 bên dưới.

**Script (EN)**
> We start from a freshly reset database. Each of us will run our own objects, and the footer of each page shows the exact call that was sent to MySQL.

### Slide 25 · Summary · E · 20"

**Gợi ý (VI)**
- Đọc 6 dấu tích theo thứ tự đề.
- Nếu thầy hỏi giới hạn:
  - chuyên biệt hoá "toàn phần" không kiểm tra được lúc INSERT (dòng ACCOUNT có trước), procedure tạo tài khoản đảm bảo;
  - tự chuyển IDLE → ASSIGNING hoặc huỷ khi quá giờ cần MySQL EVENT, ngoài phạm vi đề.

**Script (EN)**
> To summarize: all 23 tables are in BCNF or in a guarded 2NF, with CHECK constraints before triggers. The sample data covers every success and every error path. We have insert, update and delete procedures on ORDER, a business-rule trigger and a derived-attribute chain, two query procedures and two functions, and three screens running on the real database.

### Slide 26 · Thank you · E

**Script (EN)**
> Thank you. We are happy to take your questions.

(Mở sẵn slide 27, bảng FD, cho phần hỏi đáp.)

---

## 2. Lời nói cho phần demo

Mỗi khối: Gợi ý (VI) ngắn, rồi Script (EN) để nói trong lúc bấm. Bước chi tiết, tài khoản và kết quả mong đợi: [Live_script.md](Live_script.md).

### Khối 1 · A · bước 1–2 · 1'30

**Gợi ý (VI)**
- Đăng nhập khách #1 (`0901000001`), tạo đơn 110: SGN Bike, BALANCE, 5 kg, mã AHA50, 2 điểm giao, COD 150.000.
- Chỉ: ước tính 9,5 km, tổng 65.500 ₫, PAYMENT −65.500 trong sổ giao dịch.
- Sau đó gây lỗi lần lượt: mã EXP2025 (C13), 4 điểm giao (C1), COD 2.500.000 (C2). Chỉ form giữ dữ liệu.

**Script (EN)**
> I am logged in as customer 1. I create a Bike order in Saigon, paid from the wallet, five kilograms, with promotion AHA50 and two drop-offs, one with 150,000 dong cash on delivery. The procedure estimates 9.5 kilometres and a total of 65,500 dong, and the ledger already shows the payment. Now some errors. An expired promotion is rejected by C13. A fourth drop-off is rejected by C1, and the message tells the limit. Too much cash on delivery is rejected by C2. Note the form keeps everything I typed.

### Khối 2 · B · bước 3–6b · 1'30

**Gợi ý (VI)**
- Đơn 110, Edit details:
  - LOADING = 2 → phí yêu cầu 30.000, tổng 95.500, PAYMENT và ví đổi theo;
  - Express = 2 → `[C5_Request]`;
  - mã PCT10 → tổng 90.450.
- Khách #2 tạo đơn → `[C3_Wallet] … costs 113,500 VND`.
- Nạp 500 (lỗi `[TopUp_Input]`), rồi nạp 100.000, làm lại → thành công.

**Script (EN)**
> On order 110 I add two loading helpers. The request fee becomes 30,000, the total 95,500, and the payment and the wallet follow automatically: that is the B-then-A chain. Express is a yes-or-no request, so a quantity of two is rejected by C5. With promotion PCT10 the total becomes 90,450. Now customer 2, who has only 30,000 dong, tries to book: C3 refuses and states the exact cost. A top-up of 500 is too small; after topping up 100,000 the same order goes through.

### Khối 3 · C · bước 7–9, 20 · 1'30

**Gợi ý (VI)**
- Tài xế #9 Accept đơn 110 → `[C8_Eligibility] … expired on 2026-11-03`.
- Tài xế #8 → chưa xác minh; #7 → đang giữ đơn 103.
- Tài xế #6 chuyển OFFLINE, Accept → phải ONLINE; chuyển lại ONLINE.
- Nhân viên #11 mở Drivers: cột giấy tờ, #9 và #10 có giấy hết hạn.

**Script (EN)**
> Driver 9 tries to accept order 110. The C8 trigger refuses: the insurance expired on the third of November. Driver 8 is not verified, and driver 7 already holds order 103: also refused. Driver 6 goes offline and tries: refused again, a driver must be online. Driver 6 goes back online. Finally, as staff, the Drivers page shows each driver's status, wallet and papers, so the reasons we just saw are visible here.

### Khối 4 · A · bước C6, 10–14 · 1'30

**Gợi ý (VI)**
- Tài xế #6 Accept đơn 101 (hẹn 31/12 09:00) → `[C6_Schedule]` (chỉ nhận từ 08:45).
- Accept đơn 110, Start trip.
- Khách #1 Cancel → `[C7_Cancel]`: đã IN_PROCESS.
- Tài xế #6 Complete → sổ giao dịch có EARNING, COMMISSION, COD.
- Khách #1 Rate 5 sao; nút Delete biến mất. Delete đơn nháp 101 → được.

**Script (EN)**
> Driver 6 tries to accept order 101, scheduled for the thirty-first of December: C6 says it can be accepted only from 8:45 that morning. Driver 6 accepts order 110 and starts the trip. The customer can no longer cancel, because the trip is in process. The driver completes it, and the ledger now has the earning, the commission and the cash-on-delivery rows. The customer rates it five stars, and the Delete button is gone, since the order is history. A draft like order 101, which nobody accepted, can still be deleted.

### Khối 5 · D · bước 15–19 · 1'30

**Gợi ý (VI)**
- Nhân viên #12, Orders: ASSIGNING, SĐT 0901, sắp Highest → đơn 111 rồi 102. Chỉ câu CALL có 7 tham số.
- From date sau To date → `[Search_Input]`.
- Nhân viên #12 Cancel đơn 102 → `[C12_Permission]`.
- Nhân viên #11 Cancel không lý do → `[C7_Cancel]`; có lý do → CANCELLED, REFUND 40.000.
- Tài xế #7 Withdraw đơn 103 lần thứ 5 → SYSTEM huỷ, hoàn 35.000.

**Script (EN)**
> As staff, I search for orders that are assigning, for phones containing 0901, sorted by highest fee: we get order 111, the one customer 2 just created, then 102. The footer shows the call with its seven parameters. A start date after the end date is rejected by the procedure. Staff 12 has no cancel permission, so cancelling 102 fails. Staff 11 must give a reason; with a reason, the order is cancelled and 40,000 dong are refunded. Last, driver 7 withdraws from order 103 for the fifth time, so the system cancels it and refunds the customer.

### Khối 6 · E · bước 21–23 · 1'30

**Gợi ý (VI)**
- Analytics, KPI: mọi thành phố, 2026-10-01 → hôm nay, tối thiểu 2 đơn → VAN biến mất (HAVING).
- Settlement tài xế #6 → 3 đơn, ròng −144.840.
- Fleet chủ #1 rồi #4, ngày 2026-11-05 → 100 OK; 75 BLOCKED.

**Script (EN)**
> On Analytics, the KPI report for all cities since October. With a minimum of two completed orders, the van service drops out: that is the HAVING clause. The settlement of driver 6 now includes order 110: three orders and a net wallet change of minus 144,840 dong. Fleet compliance on the fifth of November: owner 1 scores 100 and may dispatch; owner 4 scores 75 and is blocked by an expired insurance. That ends our demo.

---

## 3. Nếu thiếu thời gian: demo rút gọn (★)

★1 · ★3 · ★7 · ★10 · ★12 · ★15 · ★17 · ★21 · ★22 (mỗi người ít nhất một bước). Với bản rút gọn, mỗi khối chỉ nói câu đầu và câu kết quả của Script (EN).

## 4. Chuẩn bị trước buổi

- [ ] Build slide mới nhất; mở `slides.pdf` ở chế độ trình chiếu.
- [ ] `./sql/reset_demo.sh`, rồi chạy app, đăng nhập thử một tài khoản, rồi **reset lại** (demo phải bắt đầu từ DB mới).
- [ ] Mở sẵn hai cửa sổ:
  - slide;
  - trình duyệt, chưa đăng nhập.
- [ ] Mở sẵn Workbench trên `ahamove_a2`, kèm `tests/test_1_1_a1_rules.sql`, để chạy khi thầy hỏi "gõ sai luật thì sao".
- [ ] Mỗi người đọc to Script (EN) phần mình ít nhất 2 lần, bấm giờ.
- [ ] Mỗi người trả lời được F1–F20 (phần 0 của Question.md) **không nhìn đáp án**.
- [ ] Demo chạy trước ngày **31/12/2026**, vì bước C6 dùng đơn hẹn giờ 31/12/2026 09:00.

## 5. Nếu demo lỗi

- Mở phụ lục C (slide 30–31): ảnh lỗi C8, trang tài xế, danh sách Drivers.
- Chạy test SQL tương ứng trong Workbench. Mỗi bước có trong `tests/test_<mục>_*.sql` và in PASS/FAIL.
- Nếu DB bị bẩn giữa chừng:
  - chạy `./sql/reset_demo.sh` (vài giây);
  - làm lại từ bước đầu của khối đang dở;
  - lưu ý các bước sau phụ thuộc đơn 110 tạo ở bước 1.
