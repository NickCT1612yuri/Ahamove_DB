# Kịch bản thuyết trình A2 (≈ 24 phút)

> Tài liệu nội bộ của nhóm (thư mục `docs/` sẽ bị xoá trước khi nộp). Slide: `presentation/slides.pdf` (build lại: `cd presentation && xelatex slides && xelatex slides`). Bước demo chi tiết: [Live_script.md](Live_script.md). FD: [FD_analysis.md](FD_analysis.md). Câu hỏi: [Question.md](Question.md).

## 0. Cách trình bày

**Nhịp của mỗi phần: Slide → Code → Demo**, do người phụ trách tự nói và tự bấm.

| Bước | Màn hình | Việc làm |
|---|---|---|
| ① Slide | Slide (hình A1) | Nói luật nghiệp vụ, chỉ vào hình hệ thống thật đã khảo sát ở A1 |
| ② Code | VS Code (hoặc Workbench) | Mở đúng dòng ghi trong mục **Code**, chỉ 2–3 chỗ chính |
| ③ Demo | Trình duyệt (hoặc Workbench) | Chạy các bước ghi trong mục **Demo**, chỉ vào thông báo lỗi và câu `CALL` ở chân trang |

**Mỗi slide có ba phần:**
- **Gợi ý (VI):** các ý phải nói.
- **Script (EN):** lời nói đầy đủ, đọc to 2–3 lần là thuộc.
- **Code / Demo:** chỉ có ở các slide chủ đề.

Không cần thuộc từng chữ; chỉ cần đúng tên đối tượng và đúng mã lỗi. Câu **in đậm** cuối phần là câu chuyển lời.

**Sắp xếp màn hình trước buổi**

- 3 màn hình toàn cảnh (Full Screen) của macOS theo thứ tự **slide → VS Code → trình duyệt**, chuyển bằng **Ctrl + ← / →**.
- VS Code: zoom khoảng 150% (Cmd + =). Mở sẵn 3 tab `sql/01_schema.sql`, `sql/03_programmability.sql`, `app/routes/orders.py`. Nhảy tới dòng bằng **Ctrl + G** (gõ số dòng).
- Workbench: mở sẵn tab SQL trên `ahamove_a2`, dán sẵn 2 câu lệnh của bước F và 9b (xem Live_script).
- Số dòng dưới đây đúng với code hiện tại. **Nếu sửa code thì phải dò lại số dòng.**

## 1. Khung thời gian

| Phần | Slide | Người | Thời gian |
|---|---|---|---|
| Mở đầu, A1, lược đồ, dữ liệu mẫu | 1–6 | B | 3' |
| Functional dependency (có code + demo F) | 7–10 | D | 5' |
| §2.1 Tạo đơn | 11 | A | 2'30 |
| §2.2.2 Phí → ví | 12 | B | 2'30 |
| §2.2.1 Trigger C8 | 13 | C | 2'30 |
| §2.1 Vòng đời đơn, xoá | 14 | A | 2'30 |
| §2.3.1 Tìm kiếm | 15 | D | 2'30 |
| §2.3.2 KPI, §2.4.1 quyết toán · §2.4.2 đội xe | 16 | E · C | 3' |
| Tổng kết, hỏi đáp | 17–18 | E | 0'30 + hỏi đáp |

**Tổng ≈ 24 phút.** Nếu thầy giới hạn 20 phút:
- slide 3–5 mỗi slide chỉ nói một câu;
- phần Code mỗi chủ đề chỉ mở một chỗ;
- demo chỉ chạy các bước ★ (mục 3).

**Phụ lục (chỉ mở khi được hỏi):**

| Slide | Nội dung |
|---|---|
| 19–20 | Bảng FD đầy đủ 23 quan hệ |
| 21 | Dạng chuẩn và cách cài ràng buộc |
| 22 | Luật C1–C13 được cài ở đâu |
| 23–28 | Code dự phòng, dùng khi không mở được VS Code |
| 29–32 | Ảnh màn hình dự phòng, dùng khi demo lỗi |

**Khi bị hỏi giữa chừng:**
- Người đang nói trả lời.
- Không chắc thì chuyển cho người phụ trách (cột "Ai" trong Question.md), nhưng **phải thử trả lời trước**: đề trừ điểm thành viên không hiểu phần của bạn.

---

## 2. Từng phần

### Slide 1 · Title · B · 20"

**Gợi ý (VI)**
- Chào thầy; đề tài Ahamove, nền tảng giao hàng nhiều thành phố.
- A2 = cài đặt thiết kế A1 trên MySQL 8, kèm web app gọi thẳng procedure.

**Script (EN)**
> Good morning. We are presenting Assignment 2 of our Ahamove project, a multi-city delivery platform. In Assignment 1 we designed the database; in Assignment 2 we implemented that design in MySQL 8 and built a small web application on top of it.

### Slide 2 · How we present · B · 30"

**Gợi ý (VI)**
- Giải thích nhịp: mỗi phần bắt đầu bằng hình hệ thống thật đã khảo sát ở A1, sau đó mở code thật, rồi demo ngay.
- Đọc nhanh cột Topic để thầy thấy thứ tự theo đề.
- Chân mỗi trang web in câu SQL đã gửi xuống DB.

**Script (EN)**
> For each topic we follow the same rhythm. First, a picture from the real system we surveyed in Assignment 1, to show the business rule. Then we open the actual code. Then we run it live. The table lists the topics in the order of the specification, from the schema and its functional dependencies to the reports. Every page of our application prints, in its footer, the exact SQL it sent to the database.

### Slide 3 · A1 recap · B · 30"

**Gợi ý (VI)**
- 5 nhóm dữ liệu, mỗi nhóm nửa câu.
- Ảnh: tài khoản API của một đối tác (khách doanh nghiệp) trên Partner Portal.
- Kết quả A1: EERD → 23 quan hệ, luật C1–C13. Mọi thông báo lỗi trong DB đều bắt đầu bằng mã luật.

**Script (EN)**
> We model customers, drivers, staff and partner businesses; services per city and vehicle group; orders with one pick-up and several drop-offs; vehicles with papers that expire; and a single wallet ledger. The picture is a partner's API account in the Ahamove Partner Portal, one of the screens we surveyed. A1 produced an EERD that maps to 23 relations, and thirteen groups of business rules, C1 to C13. Every error message in our database starts with one of those codes.

### Slide 4 · A1 EERD · B · 30"

**Gợi ý (VI)**
- Chỉ ba chỗ:
  - chuyên biệt hoá ACCOUNT (disjoint);
  - category OWNER (chủ xe là tài xế hoặc đối tác);
  - quan hệ ba ngôi OPERATES, sẽ quay lại ở phần FD.

**Script (EN)**
> This is our EERD. ACCOUNT has a disjoint specialization into customer, driver and staff. OWNER is a category: a vehicle owner is either a driver or a partner. And OPERATES is a ternary relationship between a driver, a service and a vehicle; it comes back in the functional dependency part.

### Slide 5 · Relational schema → MySQL · B · 40"

**Gợi ý (VI)**
- A2 cài **đúng** 23 quan hệ của mapping A1.
- Thuộc tính dẫn xuất:
  - TotalFee lưu (đối tượng §2.2.2);
  - AvgRating lưu;
  - AlertLevel không lưu, vì phụ thuộc ngày hôm nay.
- Đọc nhanh các con số.

**Script (EN)**
> We implemented the A1 mapping one-to-one: the same 23 relations, keys and foreign keys. Of the derived attributes, TotalFee and AvgRating are stored, and TotalFee is our derived attribute for section 2.2.2. AlertLevel is not stored, because it depends on today's date: a stored value would become wrong without any update. In total there are 23 tables, 35 foreign keys, 65 CHECK constraints, 30 triggers, 24 procedures and 5 functions.

### Slide 6 · Sample data · B · 30"

**Gợi ý (VI)**
- Mỗi bảng 5–31 dòng, nạp khi **bật** FK và CHECK.
- Đơn 101–109 đủ mọi trạng thái.
- "Mỗi lỗi có một diễn viên", sẽ gặp lại trong demo.

**Script (EN)**
> Every table has five to thirty-one rows, loaded with all foreign keys and CHECK constraints switched on, so every row is valid. Orders 101 to 109 cover every status. And every error has an actor: customer 2 has a low wallet; drivers 7, 8 and 9 are busy, not verified, or have expired insurance; staff member 12 cannot cancel orders. You will meet all of them in the demo.

**→ "The most important part of section 1.1 is the functional dependency analysis. [D]."**

### Slide 7 · FD method · D · 50"

**Gợi ý (VI)**
- **FD đến từ luật nghiệp vụ**, không phải từ dữ liệu.
- Bao đóng X⁺ (luật Armstrong) để tìm khoá; định nghĩa BCNF. Nếu bị hỏi thêm:
  - 3NF: hoặc vế phải là thuộc tính khoá;
  - 2NF: không phụ thuộc vào một phần khoá.
- 4 bước cho cả 23 bảng. Kết quả: 21 BCNF; ORDER, CUSTOMER 2NF có chủ ý.

**Script (EN)**
> A functional dependency X → Y says that any two rows that agree on X must agree on Y. The key word is "must": an FD comes from a business rule, not from the data we happen to have. We find keys with closures: a set of attributes is a candidate key when its closure is the whole relation and no smaller subset has that property. A relation is in BCNF when the left side of every non-trivial FD is a superkey. For all 23 relations we listed the FDs implied by rules C1 to C13, found the candidate keys, declared one primary key and made the others UNIQUE, and for any FD whose left side is not a key, we either decomposed or kept it and guarded it. Result: 21 relations in BCNF, and ORDER and CUSTOMER in 2NF by design.

### Slide 8 · FDs read from the EERD · D · 1'30 (có Code + Demo F)

**Gợi ý (VI)**
- Trái, OPERATES: VEHICLE ở phía "1" của quan hệ ba ngôi → (DriverID, CityID, GroupCode) → PlateNumber. PlateNumber ↛ DriverID (xe tải đối tác nhiều tài xế). Bao đóng của khoá = R; bỏ một thuộc tính thì không còn → khoá duy nhất → BCNF.
- Phải, ACCOUNT: SĐT, email là duy nhất → 3 khoá dự tuyển. PK = AccountID vì SĐT đổi được; hai khoá còn lại khai báo UNIQUE.

**Script (EN)**
> Here we read FDs straight from the EERD. On the left, in the ternary relationship OPERATES, VEHICLE is on the "one" side: for one service, a driver uses exactly one vehicle. So DriverID, CityID and GroupCode determine PlateNumber. The reverse is not an FD, because a partner's truck can have several drivers. The closure of those three attributes is the whole relation, and dropping any one of them breaks it, so this is the only key and OPERATION is in BCNF.
>
> On the right, ACCOUNT: the phone number and the email are unique in A1, so each determines AccountID. That gives three candidate keys. We chose AccountID as the primary key, because a phone number can change, and declared the other two UNIQUE.

**Code** (`sql/01_schema.sql`)

| Dòng | Chỉ vào |
|---|---|
| 302 | `CREATE TABLE OPERATION`: `PRIMARY KEY (DriverID, CityID, GroupCode)` |
| 62–70 | `CREATE TABLE ACCOUNT`: `PRIMARY KEY (AccountID)` và `UNIQUE KEY uk_account_phone`, `uk_account_email` |

> In the schema, the OPERATION key is simply its primary key. In ACCOUNT, the other two candidate keys are these UNIQUE constraints. Without them, two accounts could share a phone number, and the FD would be broken.

**Demo F** (Workbench): chèn một tài khoản trùng SĐT của khách #1.

> Let me try to break the FD: a new account with customer 1's phone number. MySQL refuses with "Duplicate entry for key uk_account_phone", and nothing is inserted. The key enforces the FD.

### Slide 9 · Non-key FDs kept on purpose · D · 1'

**Gợi ý (VI)**
- Hình: ORDER trong EERD, TotalFee dẫn xuất từ Fee.
- Ba FD, mỗi FD nói theo mẫu "giữ vì… / canh bằng…":
  1. fees → TotalFee: đề §2.2.2 cần thuộc tính lưu; canh bằng CHECK cùng dòng;
  2. CancelledBy → CancelledByType: SYSTEM huỷ thì không có tài khoản; canh bằng trigger đọc ACCOUNT;
  3. ParentID → PartnerID: tài khoản gốc không có cha nhưng vẫn cần PartnerID; canh bằng trigger C10.
- Quy tắc: cùng dòng → CHECK; khác dòng hoặc khác bảng → trigger (MySQL cấm subquery trong CHECK).

**Script (EN)**
> Three FDs have a left side that is not a key, and we keep each one on purpose. In ORDER, the fee columns determine TotalFee; we keep TotalFee because section 2.2.2 asks for a stored derived attribute, and a CHECK in the same row guarantees it. CancelledBy determines CancelledByType; we keep the type because a system cancellation has no account, and a trigger checks it against ACCOUNT. In CUSTOMER, ParentID determines PartnerID; a root account has no parent but still needs a partner, and a trigger checks it against the parent row. The rule we followed: if the guard reads only the same row, it is a CHECK; otherwise it must be a trigger.

**Code** (`sql/01_schema.sql`)

| Dòng | Chỉ vào |
|---|---|
| 385 | `chk_order_total_fee CHECK (TotalFee = DistanceFee + StopFee + RequestFee - Discount)` |
| 426 | `uk_order_one_active_per_driver`: khoá có điều kiện. CASE trả DriverID khi đơn ACCEPTED hoặc IN_PROCESS, ngược lại NULL; UNIQUE bỏ qua NULL. |
| 545–546 | Hai khoá có điều kiện của TRANSACTION |

> Two more keys are worth showing. A driver can hold only one active order: this CASE expression returns the driver only while the order is active, and NULL otherwise. A UNIQUE index ignores NULLs, so only active orders compete. TRANSACTION has the same kind of conditional key: one payment, refund, commission and earning per order, and one cash row per drop-off.

**Demo:** không có riêng; CHECK về phí được thấy ở phần §2.2.2.

### Slide 10 · Looks like an FD, but is not · D · 40"

**Gợi ý (VI)**
- DistanceFee, Discount là **ảnh chụp** lúc tạo đơn (C4).
- Address không xác định toạ độ.
- GroupCode → RequiredVehicleType: chỉ đúng trong dữ liệu, không có luật → SERVICE không vi phạm 2NF.
- AlertLevel phụ thuộc ngày hôm nay → bỏ cột.

**Script (EN)**
> Just as important is what we did not treat as an FD. The distance fee and discount look derivable from the tariff and the promotion, but tariffs change and rule C4 freezes the price of an order, so they are snapshots. An address does not determine coordinates. Each group code has one vehicle type in today's data, but no rule requires it, so SERVICE does not violate 2NF. And the alert level of a paper also depends on today's date, so we dropped that column. An FD is a business rule; being equal in the sample data is not enough.

**→ "Now the SQL objects. The table we chose for section 2.1 is ORDER. [A]."**

### Slide 11 · §2.1 Create an order · A · 2'30

**Gợi ý (VI)**
- Hình: trang chi tiết booking của Onwheel (khách, tài xế, điểm dừng, hoá đơn).
- Một lời gọi ghi đơn, các điểm và dòng thanh toán trong **một giao dịch**.
- Kiểm tra theo mã luật: C1, C2, C3, C6, C13, rồi C4 tính phí. Mỗi lỗi có thông báo riêng.

**Script (EN)**
> This is a booking in the real operator tool: a customer, stops, an invoice. Our insert procedure, sp_Order_Create, writes the order, its path points and its payment in one transaction. Before writing, it checks the rules by code: C1, one to MaxStops drop-offs; C2, cash on delivery within the limit; C3, a wallet payment is covered; C6, a scheduled pick-up is at least fifteen minutes ahead; C13, the promotion code the customer typed exists and is valid. Then C4 computes the fee.

**Code** (`sql/03_programmability.sql`)

| Dòng | Chỉ vào |
|---|---|
| 195 | `CREATE PROCEDURE sp_Order_Create` và các tham số |
| 263 | Kiểm tra C1, báo lỗi bằng `_raise` (`SIGNAL SQLSTATE '45000'`) |
| 55 | `_assert_promo`: mã không tồn tại / hết hạn |
| 312–317 | Tính phí C4; trả bằng ví thì `_assert_wallet` |

> Each check raises SQLSTATE 45000 with a message that starts with the rule code and says exactly what is wrong. The promotion check covers two cases: a code that does not exist, and a code outside its validity window. Here is the fee: distance fee plus stop fee minus the discount, and for a wallet payment the balance is checked before anything is inserted.

**Demo 1–2** (khách #1, New order)

> I am customer 1. The pick-up contact is already filled with my name and phone. I choose SGN Bike, pay from the wallet, five kilograms, and type the code AHA50, with two drop-offs, one with 150,000 dong cash on delivery. The order is created: 9.5 kilometres, 65,500 dong, and the payment is already in the ledger. Now the errors: a code that does not exist, SALE99, and an expired code, EXP2025, are both rejected by C13. Four drop-offs break C1, and the message states the limit. Too much cash breaks C2. Each time the form keeps what I typed.

**→ "When the customer adds services, the fee must follow. [B]."**

### Slide 12 · §2.2.2 Fee → wallet · B · 2'30

**Gợi ý (VI)**
- Hình: chi tiết đơn của Partner Portal, có các dòng phí.
- Sơ đồ từ trên xuống:
  1. đổi ORDER_REQUEST;
  2. **B** tính RequestFee, Discount, TotalFee;
  3. B ghi PAYMENT = −TotalFee;
  4. trigger TRANSACTION → **A** tính Balance = Σ sổ giao dịch, kiểm tra ≥ −CreditLimit.
- Đề: "B phải tính trước A". Ở đây A đọc đúng dòng PAYMENT do B vừa ghi.

**Script (EN)**
> In the real portal the order detail lists every fee line. Our derived attribute is the total fee, and it feeds a second derived value, the customer's balance. The specification says that when A depends on B, B must be computed first. When a special request changes, a trigger computes B: the request fee, the discount and the total. B then writes the order's payment row. That write fires the ledger trigger, which computes A, the balance, as the sum of the ledger, and checks the credit limit. So A always reads the payment that B has just written.

**Code** (`sql/03_programmability.sql`)

| Dòng | Chỉ vào |
|---|---|
| 1008–1029 | Ba trigger AFTER INSERT/UPDATE/DELETE trên ORDER_REQUEST, cùng gọi `_order_reprice` |
| 935 | `_order_reprice`: RequestFee = Σ giá × số lượng (giá lấy từ SERVICE_REQUEST) → Discount → TotalFee → UPDATE PAYMENT |
| 1063–1082 | Ba trigger trên TRANSACTION, gọi `_sync_account_balance` (dòng 1039) |

> These three triggers cover insert, update and delete of a request, and all call one procedure. It reads the price from the service, so the price is never copied into the order. It updates the total, then the payment row. And these triggers on the ledger recompute the balance whenever any transaction changes: a payment, a top-up, or a refund.

**Demo 3–6b** (khách #1 rồi khách #2)

> On order 110 I add two loading helpers. The request fee becomes 30,000 and the total 95,500; the payment and the wallet follow by themselves. Express is a yes-or-no request, so a quantity of two is refused by C5. With code PCT10 the total becomes 90,450. Now customer 2, who has 30,000 dong, books a trip: C3 refuses and states the exact cost. A top-up of 500 is too small; after a top-up of 100,000 the balance trigger updates the wallet and the same order goes through.

**→ "Now a driver wants to take order 110. [C]."**

### Slide 13 · §2.2.1 Trigger C8 · C · 2'30

**Gợi ý (VI)**
- Hình: trang kích hoạt tài xế của Onwheel (dịch vụ, loại xe, biển số, giấy tờ).
- Đọc luật C8 (4 dòng).
- **DML có thể vi phạm** (đề hỏi đúng ý này):
  - INSERT ORDER đã ACCEPTED/IN_PROCESS;
  - UPDATE ORDER đổi tài xế, trạng thái, kg, dịch vụ;
  - UPDATE OPERATION đổi xe; DELETE OPERATION khi đang có đơn.
- Vì sao trigger:
  - không thể là CHECK, vì đọc 8 bảng;
  - không chỉ đặt trong procedure, vì phải chặn cả UPDATE gõ tay.

**Script (EN)**
> Activating a driver in the real system means checking the service, the vehicle and its papers. Rule C8 says a driver may hold an order only if the account is active, verified and online with no other active order; the driver operates the order's service; the vehicle has the right type, enough capacity and no expired paper; and the wallet can absorb the cash on delivery and the commission. Four kinds of statement can break it: inserting an order that is already accepted; updating an order's driver, status, weight or service; changing the vehicle of an operation; and deleting an operation that an active order needs. It reads eight tables, so it cannot be a CHECK.

**Code** (`sql/03_programmability.sql`)

| Dòng | Chỉ vào |
|---|---|
| 842 | `trg_Order_BeforeUpdate_DriverEligibility`: chỉ kiểm tra khi có lượt gán mới hoặc đổi kg/dịch vụ |
| 830 | Trigger cùng luật cho INSERT |
| 713 | `_assert_driver_eligibility`: các kiểm tra, mỗi kiểm tra một thông báo |
| 886, 905 | Trigger trên OPERATION: đổi xe, xoá operation |

> The update trigger checks only when a driver is newly assigned, or when the weight or service changes for an order that already has one. All checks live in one helper shared by the insert trigger. And these two triggers protect the other side: changing or deleting the operation an active order depends on.

**Demo 7–9b, 20** (tài xế #9, #8, #7, #6; Workbench; nhân viên #11)

> Driver 9 sees the open orders and his own, and tries to accept order 110: refused, the insurance expired on the third of November. Driver 8 is not verified; driver 7 already holds order 103. Driver 6 goes offline and is refused too: a driver must be online. Because this is a trigger, it also stops SQL typed by hand: in Workbench, I update order 102 directly to give it to driver 7, and the same rule refuses it. Finally, the staff Drivers page shows each driver's status, wallet and papers, so the reasons are visible.

**→ "Driver 6 is back online. [A] takes the order through its life."**

### Slide 14 · §2.1 Life cycle and delete · A · 2'30

**Gợi ý (VI)**
- Hình: luồng nhận đơn của tài xế và ảnh bằng chứng giao hàng.
- UpdateLifecycle: một hành động mỗi lần gọi, kèm người thực hiện.
- Trigger Lifecycle: chỉ chuyển trạng thái hợp lệ; đơn đã đóng là lịch sử; đánh giá một lần.
- **Xoá** (đề yêu cầu giải thích):
  - mục đích: dọn đơn đặt nhầm;
  - chỉ đơn nháp chưa ai nhận, do chính khách hoặc nhân viên giám sát;
  - xoá PAYMENT trước, trigger trả tiền về ví;
  - còn lại `[Delete_Blocked]` → Cancel.

**Script (EN)**
> In the driver app an order moves through accept, start, deliver with proof, and complete. Our second update procedure performs one action per call, together with who performs it: assign, withdraw, start, complete, cancel or rate. A trigger behind it allows only legal transitions, so even a direct update cannot skip a step. Delete has a narrow purpose: removing a booking made by mistake, so it does not pollute searches and reports. It is allowed only for a draft that no driver has ever accepted, by its customer or a supervisor; its payment is deleted first and the wallet trigger refunds it. Any other order is history and must be cancelled instead.

**Code** (`sql/03_programmability.sql`)

| Dòng | Chỉ vào |
|---|---|
| 472 | `sp_Order_UpdateLifecycle`; nhánh `ASSIGN_DRIVER` (516), `CANCEL_ORDER` (582) |
| 1663 | `trg_Order_BeforeUpdate_Lifecycle`: chuyển trạng thái hợp lệ, đơn đã đóng |
| 659–693 | `sp_Order_Delete`: kiểm tra quyền, `[Delete_Blocked]` (687), xoá TRANSACTION rồi ORDER (692–693) |

> Each action is one branch of this CASE. The life-cycle trigger is the safety net under it. Here is delete: the permission check, the rule that blocks history, and the two deletes; the path points, items and requests go with the order by cascade.

**Demo C6, 10–14** (tài xế #6, khách #1)

> Driver 6 tries to accept order 101, scheduled for the thirty-first of December: C6 allows it only from 8:45 that morning. He accepts order 110 and starts the trip. The customer can no longer cancel, because the trip is in process. The driver completes it, and the ledger now has the earning, the commission and the cash rows. The customer rates it five stars, and the Delete button is gone. A draft like order 101 can still be deleted.

**→ "Now the staff view of all orders. [D]."**

### Slide 15 · §2.3.1 Search · D · 2'30

**Gợi ý (VI)**
- Hình: lịch sử đơn và bảng vai trò/quyền của Partner Portal.
- 5 bảng, 7 tham số tuỳ chọn (thành phố, trạng thái, phương thức trả, SĐT, từ ngày, đến ngày, sắp xếp).
- Join từ khoá ngoại tới khoá → mỗi đơn đúng một dòng; LEFT JOIN giữ đơn chưa có tài xế.
- Huỷ đơn cần quyền CANCEL_ORDER (C12).

**Script (EN)**
> The real portal lists orders with filters, and controls who may do what with roles. Our search procedure joins five tables and takes seven optional parameters, each used in WHERE or ORDER BY. Every join goes from a foreign key to a key, so each order appears exactly once, and the LEFT JOIN keeps orders without a driver. Cancelling from this list needs the cancel permission, rule C12.

**Code**

| File · dòng | Chỉ vào |
|---|---|
| `03_programmability.sql` 1100 | `sp_Order_SearchDetailed`: các JOIN, mẫu `(p IS NULL OR …)` |
| `03_programmability.sql` 1134 | `ORDER BY CASE p_SortBy …` |
| `app/routes/orders.py`, hàm `list_orders` | Ô lọc → tham số; khách chỉ thấy đơn của mình, tài xế thấy đơn đang chờ và đơn của mình |

> Each filter has the form "parameter is null, or the condition holds", so an empty box means no filter. The sort order is a parameter too. In the application, each box on the screen becomes one parameter of this call.

**Demo 15–19** (nhân viên #12, #11; tài xế #7)

> I search for orders that are assigning, with phones containing 0901, highest fee first: order 111 from customer 2, then 102. The footer shows the call with its seven parameters. A start date after the end date is refused. Staff 12 has no cancel permission, so cancelling 102 fails. Staff 11 must give a reason; with a reason the order is cancelled and 40,000 dong are refunded. Finally driver 7 withdraws from order 103 for the fifth time, so the system cancels it.

**→ "The last screen is for reports. [E], then [C]."**

### Slide 16 · §2.3.2 and §2.4 Reports · E, C · 3'

**Gợi ý (VI)**
- **E, KPI:**
  - COUNT, SUM, AVG; WHERE lọc từng đơn, HAVING lọc từng nhóm;
  - khoá `uk_txn_order_type` → không đếm trùng hoa hồng.
- **E, Settlement:**
  - cursor qua đơn hoàn thành của tài xế; IF theo phương thức trả;
  - query hoa hồng trong vòng lặp; kiểm tra đầu vào.
- **C, Fleet:**
  - cursor qua giấy tờ; chuỗi IF đúng ngưỡng A1 (< 7 / ≤ 14 / ≤ 30 ngày);
  - điểm = 100 − 5·nhắc − 15·cảnh báo − 25·khẩn;
  - BLOCKED nếu có giấy khẩn cấp hoặc đã hết hạn.
- Hình: quản lý đội xe với ngày hết hạn giấy tờ.

**Script (EN)**
> (E) The KPI procedure reports, per service, completed orders, drivers, revenue, commission and rating. WHERE filters single orders, GROUP BY forms one group per service, and HAVING drops groups below the minimums the user enters. The unique key on order and transaction type guarantees at most one commission row per order, so no fee is counted twice. The settlement function opens a cursor over a driver's completed orders, queries the commission of each one from the ledger, splits wallet and cash payments with an IF, and returns the net change of the driver's wallet.
>
> (C) The real fleet tool tracks paper expiry dates. Our fleet function opens a cursor over every paper of an owner's vehicles, and its IF chain is the A1 alert levels: under seven days is urgent, up to fourteen an alarm, up to thirty a reminder. The score loses points for each, and an urgent or expired paper blocks dispatch. This is where AlertLevel lives, since it depends on the reference date.

**Code** (`sql/03_programmability.sql`)

| Dòng | Người | Chỉ vào |
|---|---|---|
| 1151, 1188 | E | `sp_Service_RevenueAndDriverKPI`, `HAVING` |
| 1206, 1221 | E | `fn_CalculateDriverNetSettlement`, cursor + LOOP |
| 1285, 1322 | C | `fn_EvaluateFleetCompliance`, chuỗi IF |

**Demo 21–22 (E), 23 (C)** (nhân viên #11, Analytics)

> (E) The KPI report for all cities since October, with a minimum of two orders: the van service drops out, that is HAVING. The settlement of driver 6 now includes order 110: three orders and a net wallet change of minus 144,840 dong.
>
> (C) Fleet compliance on the fifth of November: owner 1 scores 100 and may dispatch; owner 4 scores 75 and is blocked by an expired insurance.

### Slide 17 · Summary · E · 20"

**Gợi ý (VI)**
- Đọc 6 dấu tích theo thứ tự đề.
- Nếu bị hỏi giới hạn:
  - chuyên biệt hoá "toàn phần" không kiểm tra được lúc INSERT (dòng ACCOUNT có trước); procedure tạo tài khoản đảm bảo;
  - tự chuyển IDLE → ASSIGNING hoặc tự huỷ khi quá giờ cần MySQL EVENT, ngoài phạm vi đề.

**Script (EN)**
> To summarize: all 23 tables are in BCNF or in a guarded 2NF, with CHECK constraints before triggers. The sample data covers every success and error path. We have insert, update and delete procedures on ORDER, a business-rule trigger and a derived-attribute chain, two query procedures and two functions, and three screens running on the real database.

### Slide 18 · Thank you · E

> Thank you. We are happy to take your questions.

(Mở sẵn slide 19, bảng FD, cho phần hỏi đáp.)

---

## 3. Nếu thiếu thời gian: demo rút gọn (★)

★1 · ★3 · ★7 · ★10 · ★12 · ★15 · ★17 · ★21 · ★22, cộng bước F (mỗi người ít nhất một bước). Khi chạy bản rút gọn, mỗi phần chỉ mở **một** chỗ code.

## 4. Chuẩn bị trước buổi

- [ ] Build slide mới nhất; mở `slides.pdf` ở chế độ trình chiếu.
- [ ] `./sql/reset_demo.sh`, chạy app, đăng nhập thử, rồi **reset lại** (demo phải bắt đầu từ DB mới).
- [ ] Sắp 3 màn hình: slide → VS Code (đã mở 3 tab, zoom 150%) → trình duyệt (chưa đăng nhập). Workbench đã dán sẵn câu lệnh F và 9b.
- [ ] Mỗi người tập trọn phần mình **cả ba bước** slide → code → demo, bấm giờ.
- [ ] Mỗi người trả lời được F1–F20 (phần 0 của Question.md) **không nhìn đáp án**.
- [ ] Demo trước **31/12/2026** (bước C6 dùng đơn hẹn giờ 31/12/2026 09:00).

## 5. Nếu có sự cố

- **Không mở được VS Code hoặc chữ quá nhỏ:** dùng phụ lục D (slide 23–28), là code của các đối tượng chính.
- **Demo lỗi:**
  - mở phụ lục E (slide 29–32), ảnh màn hình;
  - chạy test SQL tương ứng trong Workbench (`tests/test_<mục>_*.sql`, in PASS/FAIL).
- **DB bị bẩn giữa chừng:**
  - chạy `./sql/reset_demo.sh` (vài giây), rồi làm lại từ bước đầu của khối đang dở;
  - các bước sau phụ thuộc đơn 110 tạo ở bước 1.
