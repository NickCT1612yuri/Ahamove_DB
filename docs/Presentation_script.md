# Kịch bản thuyết trình A2 (≈ 23 phút)

> Tài liệu nội bộ của nhóm (thư mục `docs/` sẽ bị xoá trước khi nộp). **Trình chiếu bằng bản thuyết trình** `docs/presenter/slides_presenter.pdf`: giống hệt `presentation/slides.pdf` (bản nộp) nhưng có thêm thanh Code/Demo ở chân mỗi slide và phụ lục D, E. Build lại (trong `presentation/`, chạy 2 lần): `xelatex slides` cho bản nộp, `xelatex -output-directory=../docs/presenter ../docs/presenter/slides_presenter.tex` cho bản thuyết trình. Thanh Code/Demo sửa ở các dòng `\cue{số slide}{code}{demo}` trong `slides_presenter.tex`; nếu thêm/bớt slide thì phải đổi số slide ở đó. Bước demo chi tiết: [Live_script.md](Live_script.md). FD: [FD_analysis.md](FD_analysis.md). Câu hỏi: [Question.md](Question.md).

## 0. Cách trình bày

**Slide đi đúng thứ tự đề A2:** §1.1 → §1.2 → §2.1 → §2.2.1 → §2.2.2 → §2.3 → §2.4 → §3. Mỗi phần có nhịp **Slide → Code → Demo**, do người phụ trách tự nói và tự bấm.

| Bước | Màn hình | Việc làm |
|---|---|---|
| ① Slide | Slide (hình A1) | Nói yêu cầu của đề và luật nghiệp vụ, chỉ vào hình hệ thống thật đã khảo sát ở A1 |
| ② Code | VS Code (hoặc Workbench) | Mở đúng dòng ghi trong mục **Code**, chỉ 2–3 chỗ chính |
| ③ Demo | Trình duyệt (hoặc Workbench) | Chạy các bước ghi trong mục **Demo**, chỉ vào thông báo lỗi và câu `CALL` ở chân trang |

**Mỗi slide có:**
- **Gợi ý (VI):** các ý phải nói.
- **Script (EN):** lời nói đầy đủ, đọc to 2–3 lần là thuộc.
- **Code / Demo:** chỉ có ở các slide có đối tượng SQL.

Không cần thuộc từng chữ; chỉ cần đúng tên đối tượng và đúng mã lỗi. Câu **in đậm** cuối phần là câu chuyển lời.

**Sắp xếp màn hình trước buổi**

- 3 màn hình toàn cảnh (Full Screen) của macOS theo thứ tự **slide → VS Code → trình duyệt**, chuyển bằng **Ctrl + ← / →**.
- VS Code: zoom khoảng 150% (Cmd + =). Mở sẵn 3 tab `sql/01_schema.sql`, `sql/03_programmability.sql`, `app/routes/orders.py`. Nhảy tới dòng bằng **Ctrl + G** (gõ số dòng).
- Workbench: mở sẵn tab SQL trên `ahamove_a2`, dán sẵn 2 câu lệnh của bước F và 13 (xem Live_script).
- Số dòng dưới đây đúng với code hiện tại. **Nếu sửa code thì phải dò lại số dòng.**

## 1. Khung thời gian

| Phần đề | Slide | Người | Demo (Live_script) | Thời gian |
|---|---|---|---|---|
| Mở đầu | 1–2 | D | | 1' |
| §1.1 Bảng, ràng buộc, FD | 3–5 | D | F | 4'30 |
| §1.2 Dữ liệu mẫu | 6 | B | | 0'40 |
| §2.1 Thêm, sửa, xoá ORDER | 7 | A | 1–9 | 4'30 |
| §2.2.1 Trigger C8 | 8 | C | 10–14 | 3' |
| §2.2.2 Thuộc tính dẫn xuất | 9 | B | 15–18 | 3' |
| §2.3.1 Tìm kiếm · §2.3.2 KPI | 10 | D · E | 19–23 · 24 | 2'30 + 1' |
| §2.4.1 Quyết toán · §2.4.2 Đội xe | 11 | E · C | 25 · 26 | 1' + 1' |
| §3 Ứng dụng, cảm ơn | 12–13 | E | | 0'40 + hỏi đáp |

**Tổng ≈ 23 phút.** Nếu thầy giới hạn 20 phút:
- slide 3 và 5 mỗi slide chỉ nói hai câu;
- phần Code mỗi slide chỉ mở một chỗ;
- demo chỉ chạy các bước ★ (mục 3).

**Phụ lục (chỉ mở khi được hỏi; D, E chỉ có trong bản thuyết trình, bản nộp dừng ở slide 18):**

| Slide | Nội dung |
|---|---|
| 14–15 | A: bảng FD đầy đủ 23 quan hệ |
| 16–17 | B: lược đồ quan hệ; dạng chuẩn và cách cài ràng buộc |
| 18 | C: luật C1–C13 được cài ở đâu |
| 19–24 | D: code dự phòng, dùng khi không mở được VS Code |
| 25–28 | E: ảnh màn hình dự phòng, dùng khi demo lỗi |

**Khi bị hỏi giữa chừng:**
- Người đang nói trả lời.
- Không chắc thì chuyển cho người phụ trách (cột "Ai" trong Question.md), nhưng **phải thử trả lời trước**: đề trừ điểm thành viên không hiểu phần của bạn.

---

## 2. Từng slide

### Slide 1 · Title · D · 20"

**Gợi ý (VI)**
- Chào thầy; đề tài Ahamove, nền tảng giao hàng nhiều thành phố.
- A2 = cài đặt thiết kế A1 trên MySQL 8, kèm web app gọi thẳng procedure.

**Script (EN)**
> Good morning. We are presenting Assignment 2 of our Ahamove project, a multi-city delivery platform. In Assignment 1 we designed the database; in Assignment 2 we implemented that design in MySQL 8 and built a small web application on top of it.

### Slide 2 · Following the A2 requirements · D · 40"

**Gợi ý (VI)**
- Bảng đi đúng thứ tự mục của đề; cột "Our answer" là đối tượng của nhóm, cột cuối là demo.
- Nhịp mỗi phần: hình A1 → code → demo ngay.
- Chân mỗi trang web in câu SQL đã gửi xuống DB.

**Script (EN)**
> We follow the order of the specification, from section 1.1 to section 3. For each part you see the requirement, our answer, and what we will run live. Each part has the same rhythm: a picture from the real system we surveyed in Assignment 1, then the actual code, then the demo. Every page of our application prints, in its footer, the exact SQL it sent to the database.

### Slide 3 · §1.1 Tables from the A1 EERD · D · 1'

**Gợi ý (VI)**
- EERD của A1 → **đúng** 23 quan hệ của mapping A1: cùng khoá, khoá ngoại.
- Chỉ nhanh ba chỗ: chuyên biệt hoá ACCOUNT (disjoint); category OWNER; quan hệ ba ngôi OPERATES (slide sau).
- Đề: ràng buộc viết được trong `CREATE TABLE` thì **không** dùng trigger → quy tắc: cùng dòng → CHECK; khác dòng/khác bảng → trigger (MySQL cấm subquery trong CHECK).
- Thuộc tính dẫn xuất: TotalFee, AvgRating, Balance lưu; AlertLevel không lưu vì phụ thuộc ngày hôm nay.

**Script (EN)**
> This is our EERD from Assignment 1, implemented one-to-one: the same 23 relations, keys and foreign keys. ACCOUNT has a disjoint specialization into customer, driver and staff; OWNER is a category, a driver or a partner; OPERATES is a ternary relationship, we come back to it on the next slide. The specification says a constraint that fits in CREATE TABLE must not be a trigger. So our rule is simple: if the check reads only the same row, it is a CHECK constraint, 65 of them; if it reads other rows or other tables, it is a trigger. Of the derived attributes, the total fee, the average rating and the wallet balance are stored; the alert level of a paper is not, because it depends on today's date.

**Code** (`sql/01_schema.sql`)

| Dòng | Chỉ vào |
|---|---|
| 324 | `CREATE TABLE \`ORDER\``: các CHECK cùng dòng, ví dụ `chk_order_total_fee` (385) |

**Demo:** không có riêng; demo F ở slide sau.

### Slide 4 · §1.1 Keys come from the FDs · D · 2' (có Code + Demo F)

**Gợi ý (VI)**
- Phương pháp (một câu): FD lấy từ luật C1–C13, **không** từ dữ liệu → bao đóng X⁺ → khoá dự tuyển → PK + UNIQUE. BCNF: mọi vế trái là siêu khoá.
- Trái, OPERATES: VEHICLE ở phía "1" → (DriverID, CityID, GroupCode) → PlateNumber. PlateNumber ↛ DriverID (xe đối tác nhiều tài xế). Khoá duy nhất → BCNF.
- Phải, ACCOUNT: SĐT, email duy nhất → 3 khoá dự tuyển. PK = AccountID vì SĐT đổi được; hai khoá còn lại UNIQUE.
- Kết quả: 21 quan hệ BCNF (2 còn lại ở slide sau).

**Script (EN)**
> A functional dependency X → Y says that rows that agree on X must agree on Y, and "must" means it comes from a business rule, not from the data we happen to have. From rules C1 to C13 we listed the FDs of every relation, found the candidate keys with closures, declared one primary key and made the others UNIQUE.
>
> On the left, in OPERATES, VEHICLE is on the "one" side: for one service, a driver uses exactly one vehicle. So DriverID, CityID and GroupCode determine PlateNumber. The reverse is not an FD, because a partner's truck can have several drivers. That is the only key, so OPERATION is in BCNF. On the right, the phone number and the email each determine AccountID, so ACCOUNT has three candidate keys. AccountID is the primary key because a phone number can change; the other two are UNIQUE. Result: 21 relations in BCNF.

**Code** (`sql/01_schema.sql`)

| Dòng | Chỉ vào |
|---|---|
| 302 | `CREATE TABLE OPERATION`: `PRIMARY KEY (DriverID, CityID, GroupCode)` |
| 62–70 | `CREATE TABLE ACCOUNT`: `PRIMARY KEY (AccountID)`, `UNIQUE KEY uk_account_phone`, `uk_account_email` |
| 426 | `uk_order_one_active_per_driver` (nếu còn giờ): khoá có điều kiện, CASE trả DriverID khi đơn đang chạy, ngược lại NULL; UNIQUE bỏ qua NULL |

> In the schema, the OPERATION key is its primary key, and the other two keys of ACCOUNT are these UNIQUE constraints. Without them two accounts could share a phone number and the FD would be broken.

**Demo F** (Workbench): chèn một tài khoản trùng SĐT của khách #1.

> Let me try to break the FD: a new account with customer 1's phone number. MySQL refuses with "Duplicate entry for key uk_account_phone", and nothing is inserted. The key enforces the FD.

### Slide 5 · §1.1 FDs kept, and what is not an FD · D · 1'30

**Gợi ý (VI)**
- **Trái, ba FD vế trái không phải khoá, giữ có chủ ý** (theo mẫu "giữ vì… / canh bằng…"):
  1. fees → TotalFee: đề §2.2.2 cần thuộc tính lưu; canh bằng CHECK cùng dòng;
  2. CancelledBy → CancelledByType: SYSTEM huỷ thì không có tài khoản; canh bằng trigger đọc ACCOUNT;
  3. ParentID → PartnerID: tài khoản gốc không có cha nhưng vẫn cần PartnerID; canh bằng trigger C10.
  → ORDER, CUSTOMER ở 2NF có chủ ý.
- **Phải, không phải FD:**
  - DistanceFee là ảnh chụp lúc tạo đơn (C4), bảng giá đổi không ảnh hưởng;
  - Address không xác định toạ độ;
  - GroupCode → loại xe: chỉ đúng trong dữ liệu, không có luật → SERVICE không vi phạm 2NF;
  - AlertLevel phụ thuộc ngày hôm nay → bỏ cột.

**Script (EN)**
> Three FDs have a left side that is not a key, and we keep each one on purpose. The fee columns determine the total fee; section 2.2.2 asks for a stored derived attribute, and a CHECK in the same row guarantees it. CancelledBy determines its type; a system cancellation has no account, and a trigger checks the type against ACCOUNT. ParentID determines PartnerID; a root account has no parent but still needs a partner, and a trigger checks it. So ORDER and CUSTOMER are in 2NF by design.
>
> On the right, what we did not treat as an FD. The distance fee is a snapshot, frozen by rule C4 when the order is created. An address does not determine coordinates. Each group code has one vehicle type today, but no rule requires it. And the alert level depends on today's date, so we dropped that column. An FD is a business rule; being equal in the sample data is not enough.

**→ "Section 1.2, the sample data. [B]."**

### Slide 6 · §1.2 Sample data · B · 40"

**Gợi ý (VI)**
- Mỗi bảng 5–31 dòng, nạp khi **bật** FK và CHECK.
- Đơn 101–109 đủ mọi trạng thái.
- "Mỗi lỗi có một diễn viên", sẽ gặp lại trong demo.

**Script (EN)**
> Every table has five to thirty-one rows, loaded with all foreign keys and CHECK constraints switched on, so every row is valid. Orders 101 to 109 cover every status. And every error has an actor: customer 2 has a low wallet; drivers 7, 8 and 9 are busy, not verified, or have expired insurance; staff member 12 cannot cancel orders. You will meet all of them in the demo.

**Code:** `sql/02_seed.sql`, đầu file có bảng "ID nào dùng cho bước demo nào".

**→ "Section 2.1. The table we chose is ORDER. [A]."**

### Slide 7 · §2.1 Insert, update, delete on ORDER · A · 4'30

**Gợi ý (VI)**
- Hình: trang chi tiết booking của Onwheel (khách, điểm dừng, hoá đơn).
- **Insert** `sp_Order_Create`: ghi đơn, các điểm, dòng thanh toán trong **một giao dịch**. Kiểm tra theo mã luật C1, C2, C3, C6, C13, rồi C4 tính phí; mỗi lỗi một thông báo riêng.
- **Update**, hai procedure:
  - `sp_Order_UpdateDetails`: kg, mã khuyến mãi, giờ hẹn, yêu cầu đặc biệt; chỉ khi chưa có tài xế nhận. **Lộ trình không sửa**: phí quãng đường bị đóng băng (C4); muốn đổi thì huỷ và đặt lại;
  - `sp_Order_UpdateLifecycle`: một hành động mỗi lần gọi, kèm người thực hiện; trigger Lifecycle bên dưới chỉ cho chuyển trạng thái hợp lệ.
- **Delete** (đề yêu cầu giải thích):
  - mục đích: dọn đơn đặt nhầm để không làm bẩn tìm kiếm, báo cáo, sổ giao dịch;
  - chỉ đơn IDLE/ASSIGNING chưa ai từng nhận, do chính khách hoặc nhân viên có SUPERVISE_ORDER;
  - xoá PAYMENT trước, trigger trả tiền về ví; điểm, hàng, yêu cầu xoá theo cascade;
  - còn lại `[Delete_Blocked]` → Cancel, vì đơn đã là lịch sử.

**Script (EN)**
> This is a booking in the real operator tool: a customer, stops, an invoice. Our insert procedure writes the order, its path points and its payment in one transaction. Before writing, it checks each rule by code: C1, one to MaxStops drop-offs; C2, cash on delivery within the limit; C3, a wallet payment is covered; C6, a scheduled pick-up at least fifteen minutes ahead; C13, a valid promotion code. Then C4 computes the fee.
>
> Updating has two procedures. UpdateDetails changes weight, promotion, schedule and special requests, only before a driver accepts. The route is not editable: its fee is frozen by C4, so a new route means cancel and book again. UpdateLifecycle performs one action per call, with the person who performs it: accept, withdraw, start, complete, cancel or rate; a trigger behind it allows only legal transitions.
>
> Delete has a narrow purpose: removing a booking made by mistake. It is allowed only while no driver has ever accepted the order, by its customer or a supervisor. Any other order is history and must be cancelled instead.

**Code** (`sql/03_programmability.sql`)

| Dòng | Chỉ vào |
|---|---|
| 195 | `sp_Order_Create` và các tham số |
| 263 | Kiểm tra C1, báo lỗi bằng `_raise` (`SIGNAL SQLSTATE '45000'`) |
| 312–317 | Tính phí C4; trả bằng ví thì `_assert_wallet` |
| 362 | `sp_Order_UpdateDetails`: không có tham số km, giữ `DistanceFee` |
| 466 | `sp_Order_UpdateLifecycle`; nhánh `ASSIGN_DRIVER` (510), `CANCEL_ORDER` (576) |
| 653–687 | `sp_Order_Delete`: quyền, `[Delete_Blocked]` (681), xoá TRANSACTION rồi ORDER (686–687) |

> Each check raises SQLSTATE 45000 with a message that starts with the rule code. Here is the fee, and the wallet check before anything is inserted. UpdateDetails has no distance parameter, so the frozen fee cannot drift from the route. Each lifecycle action is one branch of this CASE. And delete: the permission check, the rule that blocks history, and the two deletes.

**Demo 1–9** (khách #1, tài xế #6)

> I am customer 1. The pick-up contact is already filled in. SGN Bike, wallet payment, five kilograms, code AHA50, two drop-offs with 150,000 dong cash on delivery on the first. Order 110 is created: 9.5 kilometres, 65,500 dong, and the payment is already in the ledger. Now the errors: SALE99 does not exist, EXP2025 has expired, four drop-offs break C1, too much cash breaks C2; the form keeps what I typed.
>
> I edit order 110: three kilograms and code PCT10. The total becomes 63,450 and the payment follows.
>
> Driver 6 tries order 101, scheduled for the thirty-first of December: C6 allows it only from 8:45 that morning. He accepts order 110 and starts the trip. Now the customer cannot cancel, the trip is in process. The driver completes it; the ledger has the earning, the commission and the cash rows. The customer rates five stars, and the Delete button is gone. The draft order 101 can still be deleted.

**→ "Driver 6 passed the eligibility check silently. Let us see who fails it. [C]."**

### Slide 8 · §2.2.1 Trigger: driver eligibility (C8) · C · 3'

**Gợi ý (VI)**
- Hình: trang kích hoạt tài xế của Onwheel (dịch vụ, loại xe, biển số, giấy tờ).
- Đọc luật C8.
- **DML có thể vi phạm** (đề hỏi đúng ý này):
  - INSERT ORDER đã ACCEPTED/IN_PROCESS; UPDATE ORDER đổi tài xế, trạng thái, kg, dịch vụ;
  - UPDATE OPERATION đổi xe; DELETE OPERATION khi đang có đơn.
- Vì sao trigger: đọc 8 bảng nên không thể là CHECK; BEFORE nên dòng sai không bao giờ được ghi; chặn cả UPDATE gõ tay.

**Script (EN)**
> Activating a driver in the real system means checking the service, the vehicle and its papers. Rule C8 says a driver may hold an order only if the account is active, verified and online with no other active order; the driver operates the order's service; the vehicle has the right type, enough capacity and no expired paper; and the wallet can absorb the cash on delivery and the commission. Four statements can break it: inserting an order that is already accepted; updating an order's driver, status, weight or service; changing the vehicle of an operation; and deleting an operation that an active order needs. It reads eight tables, so it cannot be a CHECK, and the triggers run before the row is written.

**Code** (`sql/03_programmability.sql`)

| Dòng | Chỉ vào |
|---|---|
| 836 | `trg_Order_BeforeUpdate_DriverEligibility`: chỉ kiểm tra khi có lượt gán mới hoặc đổi kg/dịch vụ |
| 824 | Trigger cùng luật cho INSERT |
| 707 | `_assert_driver_eligibility`: các kiểm tra, mỗi kiểm tra một thông báo |
| 880, 899 | Trigger trên OPERATION: đổi xe, xoá operation |

> The update trigger checks only when a driver is newly assigned, or when the weight or service changes for an order that already has one. All checks live in one helper shared by the insert trigger. These two triggers protect the other side: changing or deleting the operation an active order depends on.

**Demo 10–14** (tài xế #9, #8, #7, #6; Workbench; nhân viên #11)

> Driver 9's account shows his insurance in red. He sees only open orders and his own, and tries to accept order 102: refused, the insurance expired on the third of November. Driver 8 is not verified; driver 7 already holds order 103. Driver 6 goes offline and is refused: a driver must be online. Because this is a trigger, it also stops SQL typed by hand: in Workbench I give order 102 to driver 7 directly, and the same rule refuses it. The staff Drivers page shows every driver's papers, so the reasons are visible.

**→ "Back to the customer: what happens to the money when an order changes. [B]."**

### Slide 9 · §2.2.2 Derived attributes: fee → wallet · B · 3'

**Gợi ý (VI)**
- Hình: chi tiết đơn của Partner Portal, có các dòng phí.
- **DML ảnh hưởng:** INSERT/UPDATE/DELETE trên ORDER_REQUEST (→ B) và trên TRANSACTION (→ A).
- Sơ đồ từ trên xuống:
  1. đổi ORDER_REQUEST;
  2. **B** tính RequestFee, Discount, TotalFee;
  3. B ghi PAYMENT = −TotalFee;
  4. trigger TRANSACTION → **A** tính Balance = Σ sổ giao dịch, kiểm tra ≥ −CreditLimit.
- Đề: "B phải tính trước A". Ở đây A đọc đúng dòng PAYMENT do B vừa ghi.

**Script (EN)**
> In the real portal the order detail lists every fee line. Our derived attribute is the total fee, and it feeds a second derived value, the customer's balance. The specification says that when A depends on B, B must be computed first. Inserting, updating or deleting a special request fires a trigger that computes B: the request fee, the discount and the total. B then writes the order's payment row. Any insert, update or delete on the ledger fires the second trigger, which computes A, the balance, as the sum of the ledger, and checks the credit limit. So A always reads the payment that B has just written.

**Code** (`sql/03_programmability.sql`)

| Dòng | Chỉ vào |
|---|---|
| 1002–1023 | Ba trigger AFTER INSERT/UPDATE/DELETE trên ORDER_REQUEST, cùng gọi `_order_reprice` |
| 929 | `_order_reprice`: RequestFee = Σ giá × số lượng (giá lấy từ SERVICE_REQUEST) → Discount → TotalFee → UPDATE PAYMENT |
| 1057–1076 | Ba trigger trên TRANSACTION, gọi `_sync_account_balance` (dòng 1033) |

> These three triggers cover insert, update and delete of a request, and all call one procedure. It reads the price from the service, so the price is never copied into the order. It updates the total, then the payment row. And these triggers on the ledger recompute the balance whenever any transaction changes: a payment, a top-up, or a refund.

**Demo 15–18** (khách #2)

> Customer 2 has 30,000 dong and books a trip: C3 refuses and states the exact cost, 86,500. A top-up of 500 is too small; after a top-up of 100,000 the ledger trigger updates the wallet to 130,000, and the same order goes through as order 111. Now I add two loading helpers: the request fee becomes 30,000, the total 116,500, and the payment and the wallet follow by themselves. Express is a yes-or-no request, so a quantity of two is refused by C5.

**→ "Section 2.3: the two query procedures. [D] first."**

### Slide 10 · §2.3 Two query procedures · D, E · 3'30

**Gợi ý (VI)**
- Hình: lịch sử đơn có bộ lọc trên Partner Portal.
- **D, §2.3.1 Search** (đề: ≥ 2 bảng, WHERE, ORDER BY; ít nhất một procedure dùng bảng §2.1):
  - 5 bảng, bắt đầu từ ORDER; 7 tham số tuỳ chọn; ORDER BY do người dùng chọn;
  - join từ khoá ngoại tới khoá → mỗi đơn đúng một dòng; LEFT JOIN giữ đơn chưa có tài xế.
- **E, §2.3.2 KPI** (đề: aggregate, GROUP BY, HAVING, WHERE, ORDER BY, ≥ 2 bảng):
  - COUNT, SUM, AVG theo dịch vụ; WHERE lọc từng đơn, HAVING lọc từng nhóm;
  - khoá `uk_txn_order_type` → không đếm trùng hoa hồng.

**Script (EN)**
> (D) The real portal lists orders with filters. Our search procedure starts from ORDER, the table of section 2.1, joins five tables and takes seven optional parameters, each used in WHERE, and the sort order chosen by the user. Every join goes from a foreign key to a key, so each order appears once, and the LEFT JOIN keeps orders without a driver.
>
> (E) The KPI procedure reports, per service, completed orders, drivers, revenue, commission and rating. WHERE filters single orders by city and dates, GROUP BY forms one group per service, HAVING drops groups below the minimums the user enters, and the result is ordered by revenue. The unique key on order and transaction type guarantees one commission row per order, so nothing is counted twice.

**Code** (`sql/03_programmability.sql`)

| Dòng | Người | Chỉ vào |
|---|---|---|
| 1094 | D | `sp_Order_SearchDetailed`: các JOIN, mẫu `(p IS NULL OR …)` |
| 1128 | D | `ORDER BY CASE p_SortBy …` |
| `app/routes/orders.py` 122 | D | `list_orders`: mỗi ô lọc → một tham số; khách chỉ thấy đơn của mình, tài xế thấy đơn đang chờ và đơn của mình |
| 1145, 1182 | E | `sp_Service_RevenueAndDriverKPI`, `HAVING` |

**Demo 19–23 (D), 24 (E)** (nhân viên #12, #11; tài xế #7)

> (D) I search for orders that are assigning, with phones containing 0901, highest fee first: order 111 from customer 2, 116,500 dong, then 102. The footer shows the call with its parameters. A start date after the end date is refused. From the same list, staff 12 tries to cancel 102: no permission, C12. Staff 11 must give a reason; with a reason the order is cancelled and 40,000 dong are refunded. Driver 7 withdraws from order 103 for the fifth time, so the system cancels it.
>
> (E) The KPI report for all cities since October with at least two completed orders: only SGN Bike remains, the van service is dropped by HAVING.

### Slide 11 · §2.4 Two functions · E, C · 2'

**Gợi ý (VI)**
- Hình: quản lý đội xe với ngày hết hạn giấy tờ.
- Bảng trên slide = 4 yêu cầu của đề: tham số + kiểm tra đầu vào; cursor + LOOP; IF trên dữ liệu truy vấn; kết quả.
- **E, Settlement:** cursor qua đơn hoàn thành của tài xế; query hoa hồng trong vòng lặp; IF theo phương thức trả → thay đổi ròng của ví.
- **C, Fleet:** cursor qua giấy tờ; chuỗi IF đúng ngưỡng A1 (< 7 / ≤ 14 / ≤ 30 ngày); điểm = 100 − 5·nhắc − 15·cảnh báo − 25·khẩn; BLOCKED nếu có giấy khẩn/hết hạn. Đây là nơi AlertLevel được tính.

**Script (EN)**
> (E) Both functions meet the same four requirements: parameters with input checks, a cursor with a loop, IF statements on queried data, and a computed result. The settlement function opens a cursor over a driver's completed orders, queries the commission of each one, splits wallet and cash payments with an IF, and returns the net change of the driver's wallet.
>
> (C) The real fleet tool tracks paper expiry dates. Our fleet function opens a cursor over every paper of an owner's vehicles, and its IF chain is the A1 alert levels: under seven days urgent, up to fourteen an alarm, up to thirty a reminder. The score loses points for each, and an urgent or expired paper blocks dispatch. This is where the alert level lives, since it depends on the reference date.

**Code** (`sql/03_programmability.sql`)

| Dòng | Người | Chỉ vào |
|---|---|---|
| 1200, 1215, 1248 | E | `fn_CalculateDriverNetSettlement`, cursor, IF theo phương thức trả |
| 1279, 1316 | C | `fn_EvaluateFleetCompliance`, chuỗi IF |

**Demo 25 (E), 26 (C)** (nhân viên #11, Analytics)

> (E) The settlement of driver 6 includes order 110: three orders, and a net wallet change of minus 166,440 dong.
>
> (C) Fleet compliance on the fifth of November: owner 1 scores 100 and may dispatch; owner 4 scores 75 and is blocked by an expired insurance.

### Slide 12 · §3 Application · E · 40"

**Gợi ý (VI)**
- Ba màn hình đúng ba mục của đề; tất cả đã dùng trong demo.
- Mọi thao tác ghi đi qua procedure §2.1; trình duyệt kiểm tra trước, DB luôn quyết định; chân trang in câu SQL.

**Script (EN)**
> Section 3 is the application you have just seen. Screen 3.1, new order and order detail, calls the four procedures of section 2.1. Screen 3.2, the order list, calls the search procedure and lets you act on each row. Screen 3.3, analytics, calls the KPI procedure and both functions. Every write goes through a procedure; the browser checks first, but the database always decides; and every page shows the SQL it sent.

### Slide 13 · Thank you · E

> Thank you. We are happy to take your questions.

(Mở sẵn slide 14, bảng FD, cho phần hỏi đáp.)

---

## 3. Nếu thiếu thời gian: demo rút gọn (★)

F · ★1 · ★3 · ★5 · ★7 · ★10 · ★13 · ★16 · ★17 · ★19 · ★21 · ★24 · ★25 · ★26 (mỗi người ít nhất một bước). Khi chạy bản rút gọn, mỗi phần chỉ mở **một** chỗ code.

## 4. Chuẩn bị trước buổi

- [ ] Build cả hai bản slide; mở `docs/presenter/slides_presenter.pdf` ở chế độ trình chiếu.
- [ ] `./sql/reset_demo.sh`, chạy app, đăng nhập thử, rồi **reset lại** (demo phải bắt đầu từ DB mới).
- [ ] Sắp 3 màn hình: slide → VS Code (đã mở 3 tab, zoom 150%) → trình duyệt (chưa đăng nhập). Workbench đã dán sẵn câu lệnh F và 13.
- [ ] Mỗi người tập trọn phần mình **cả ba bước** slide → code → demo, bấm giờ.
- [ ] Mỗi người trả lời được F1–F20 (phần 0 của Question.md) **không nhìn đáp án**.
- [ ] Demo trước **31/12/2026** (bước 4 dùng đơn hẹn giờ 31/12/2026 09:00).

## 5. Nếu có sự cố

- **Không mở được VS Code hoặc chữ quá nhỏ:** dùng phụ lục D (slide 19–24), là code của các đối tượng chính.
- **Demo lỗi:** mở phụ lục E (slide 25–28), ảnh màn hình.
- **DB bị bẩn giữa chừng:**
  - chạy `./sql/reset_demo.sh` (vài giây), rồi làm lại từ bước đầu của khối đang dở;
  - các bước sau phụ thuộc đơn 110 tạo ở bước 1 và đơn 111 tạo ở bước 16.
