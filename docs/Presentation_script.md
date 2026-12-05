# Kịch bản thuyết trình A2 (20–25 phút)

> Tài liệu nội bộ của nhóm (thư mục `docs/` sẽ bị xoá trước khi nộp). Slide: `presentation/slides.pdf` (build lại: `cd presentation && xelatex slides && xelatex slides`). Demo: [Live_script.md](Live_script.md). FD: [FD_analysis.md](FD_analysis.md). Câu hỏi: [Question.md](Question.md).

## 0. Khung thời gian

| Phần | Slide | Người | Thời gian |
|---|---|---|---|
| Mở đầu, ôn lại A1, bản đồ đề | 1–6 | B | 3' |
| §1.1 Lược đồ và **Functional Dependency** | 7–13 | D | 4' |
| §1.2 Dữ liệu mẫu | 14 | B | 0'30 |
| §2.1 Procedure trên ORDER | 15–16 | A | 1'30 |
| §2.2.1 Trigger C8 | 17 | C | 1' |
| §2.2.2 Chuỗi dẫn xuất | 18 | B | 1' |
| §2.3.1 Tìm kiếm | 19 | D | 0'45 |
| §2.3.2 KPI, §2.4.1 Quyết toán | 20–21 | E | 1'30 |
| §2.4.2 Đội xe | 22 | C | 0'45 |
| §3 Ba màn hình (lướt nhanh, sẽ demo) | 23–25 | A, D, E | 0'45 |
| **Demo trực tiếp** | 26 | A → B → C → A → D → E | 9' |
| Tổng kết, hỏi đáp | 27–28 | E | 0'30 + hỏi đáp |

**Tổng ≈ 24 phút.** Nếu thầy giới hạn 20 phút: bỏ slide 4 (EERD, chỉ nói một câu), lướt 23–25, và rút demo còn các bước có dấu ★ ở mục 3.

**Quy tắc chung**

- Trên slide là tiếng Anh, nói bằng tiếng Việt cũng được. **Tên đối tượng và mã lỗi đọc nguyên văn** (`sp_Order_Create`, `[C8_Eligibility]`).
- Mỗi người nói xong phần mình thì chuyển lời bằng một câu nối (đã ghi sẵn bên dưới).
- Thầy hỏi giữa chừng thì người đang nói trả lời. Không chắc thì chuyển cho người phụ trách (cột "Ai" trong Question.md), nhưng **phải thử trả lời trước**: đề trừ điểm thành viên không hiểu phần của bạn.
- Phụ lục (slide 29–34) chỉ mở khi thầy hỏi: bảng FD đầy đủ (A), A1 → nơi cài đặt (B), 30 trigger (C), ảnh dự phòng khi demo lỗi (D).

---

## 1. Lời nói theo từng slide

### Slide 1–2 · B · Mở đầu

- "Nhóm em làm Ahamove, nền tảng giao hàng nhiều thành phố. A2 cài đặt đúng thiết kế A1 trên MySQL 8, kèm web app Flask gọi thẳng procedure."
- Slide 2: giới thiệu 5 người và phần của từng người. Nói rõ hai phần: **slide trước, demo sau**, mỗi người tự demo đối tượng của mình.

### Slide 3–5 · B · Ôn lại A1

- Slide 3: kể 5 nhóm dữ liệu (tài khoản, dịch vụ, đơn, đội xe, ví). Ảnh bên phải là hệ thống thật đã khảo sát ở A1.
- Slide 4 (EERD): chỉ ba chỗ: chuyên biệt hoá ACCOUNT (d), category OWNER (u), quan hệ ba ngôi OPERATES. Không đọc hết.
- Slide 5: "A2 cài **đúng 23 quan hệ** của mapping A1." Nhấn mạnh ba thuộc tính dẫn xuất:
  - TotalFee **lưu** (là đối tượng §2.2.2);
  - AvgRating **lưu**;
  - AlertLevel **không lưu**, vì phụ thuộc ngày hôm nay. "Bạn D sẽ giải thích bằng FD."

### Slide 6 · B · Bản đồ đề

- Đọc nhanh theo cột: mục đề → đối tượng → file/màn hình. "Phần tiếp theo đi đúng thứ tự này."
- **Chuyển lời:** "Phần 1.1, cũng là phần thầy quan tâm nhất là FD, bạn D trình bày."

### Slide 7 · D · Cách nhóm dùng FD

- Định nghĩa FD, bao đóng, khoá, 2NF/3NF/BCNF (cột trái, nói nhanh).
- **Quy trình 5 bước** (cột phải) là ý chính: FD lấy từ luật A1, sau đó bao đóng, khoá, PK/UNIQUE, rồi BCNF. FD không phải khoá thì tách hoặc giữ có canh gác.
- Kết quả: 21 bảng BCNF; ORDER, CUSTOMER 2NF có chủ ý; TRANSACTION có khoá có điều kiện.

### Slide 8 · D · OPERATION

- "Đây là FD duy nhất A1 viết ra." Đọc FD trong khung xanh.
- Tính bao đóng bằng lời: ba thuộc tính cho ra cả bảng; bỏ một cái thì không được. Nên đây là khoá duy nhất, đạt BCNF.
- Phản ví dụ: PlateNumber không xác định DriverID (xe đối tác nhiều tài xế).
- Nối sang C: "Trigger C8 của bạn C dựa vào khoá này để tìm đúng một xe."

### Slide 9 · D · ACCOUNT

- Ba khoá dự tuyển, chứng minh `{PhoneNumber}⁺ = R`.
- Vì sao PK là AccountID (SĐT đổi được). Khoá còn lại khai báo UNIQUE; thiếu UNIQUE là phá FD.

### Slide 10 · D · Kết luận cho 23 bảng

- Chỉ vào ba nhóm BCNF. Rồi dừng ở hai dòng tô màu: ORDER, CUSTOMER là 2NF.
- "Không có phụ thuộc một phần khoá vì mọi khoá ghép là của thực thể yếu hoặc M:N."

### Slide 11 · D · FD không phải khoá, giữ có canh gác

Ba ý, mỗi ý theo dạng **giữ vì… / canh bằng…**:

1. fees → TotalFee: giữ vì đề §2.2.2 cần thuộc tính dẫn xuất được lưu; canh bằng **CHECK cùng dòng**, nên không thể lệch.
2. CancelledBy → CancelledByType: giữ vì SYSTEM huỷ thì không có tài khoản; canh bằng trigger đọc ACCOUNT.
3. ParentID → PartnerID: giữ vì tài khoản gốc cần PartnerID và khoá ngoại ghép; canh bằng trigger C10.

Câu chốt: "Tách bảng không làm luật biến mất: nó quay lại thành join và kiểm tra giữa các bảng."

### Slide 12 · D · Trông giống FD mà không phải

- Chọn 3 dòng để nói: DistanceFee là **ảnh chụp** (bảng giá đổi); GroupCode → RequiredVehicleType chỉ đúng trong dữ liệu; AlertLevel phụ thuộc ngày hôm nay nên bỏ cột.
- Câu chốt dưới slide: "FD là luật nghiệp vụ, không phải trùng hợp trong dữ liệu mẫu."

### Slide 13 · D · CHECK trước, trigger khi cần

- Ba tầng: một dòng → CHECK (65 cái); khoá/FD → PK/UNIQUE; nhiều bảng → trigger. Đây là câu trả lời cho ý "constraints that can be enforced in table creation should not be implemented using triggers".
- Lướt bảng trigger §1.1 bên phải; nói "kiểm tra bằng test 1.1, 25 ca PASS".
- **Chuyển lời:** "Dữ liệu mẫu để chứng minh những luật này, bạn B."

### Slide 14 · B · Dữ liệu mẫu

- Mọi bảng ≥ 5 dòng; nạp khi **bật** FK và CHECK, nên mọi dòng hợp lệ.
- "Mỗi lỗi có một diễn viên": khách 2 ít tiền, tài xế 7/8/9, nhân viên 12, đơn 103 đã rút 4 lần.
- **Chuyển lời:** "Bảng chọn cho §2.1 là ORDER, bạn A."

### Slide 15–16 · A · Procedure trên ORDER

- 15: một lời gọi tạo đơn, điểm và thanh toán trong **một giao dịch**. Đọc danh sách kiểm tra theo mã C1–C13. Chỉ đoạn code C1 và đoạn tính phí. Hai thông báo lỗi mẫu ở dưới.
- 16: hai procedure sửa (vì sao tách: sửa nội dung và chuyển trạng thái có luật khác nhau). Trigger Lifecycle canh gác.
- **Xoá:** đọc đủ ba ý mục đích, khi nào được, khi nào bị từ chối (đề yêu cầu giải thích rõ).
- **Chuyển lời:** "Khi tài xế nhận đơn, trigger C8 của bạn C chạy."

### Slide 17 · C · Trigger C8

- Đọc luật C8. Rồi **liệt kê DML có thể vi phạm** (đề hỏi đúng ý này).
- Vì sao trigger mà không phải CHECK (đọc 8 bảng) và không phải chỉ procedure (chặn cả UPDATE gõ tay).
- Chỉ code: chỉ kiểm tra khi có lượt gán mới hoặc đổi kg, dịch vụ. FD link ở dưới.

### Slide 18 · B · Chuỗi dẫn xuất B → A

- Đi theo sơ đồ từ trên xuống: đổi yêu cầu đặc biệt → B tính RequestFee, Discount, TotalFee → B sửa dòng PAYMENT → trigger TRANSACTION → A tính Balance.
- Câu của đề: "B phải tính trước A". Ở đây A đọc PAYMENT do B vừa ghi.
- FD view: B giữ FD fees → TotalFee; A giữ Balance = SUM; không lưu giá trong ORDER_REQUEST.

### Slide 19 · D · Tìm kiếm

- 5 bảng, 7 tham số WHERE và ORDER BY, đều tuỳ chọn. Kiểm tra ngày và escape `%`, `_`.
- Lập luận FD: join đi từ khoá ngoại tới khoá nên mỗi đơn đúng một dòng.

### Slide 20–21 · E · KPI và quyết toán

- 20: WHERE lọc từng đơn, HAVING lọc từng nhóm. Hai lập luận FD: GROUP BY tên không tách nhóm; khoá có điều kiện chống đếm trùng hoa hồng.
- 21: cursor, LOOP, IF, câu truy vấn trong vòng lặp, kiểm tra đầu vào (đủ 4 ý đề yêu cầu). Kết quả cho tài xế 6 sau demo.

### Slide 22 · C · Đội xe

- Cursor qua giấy tờ; chuỗi IF đúng ngưỡng AlertLevel của C9.
- Nối với slide 12: "Vì AlertLevel không phải FD trên dữ liệu đã lưu, nhóm tính nó ở đây, theo ngày tham chiếu."

### Slide 23–25 · A, D, E · Ba màn hình

- Mỗi người một câu: màn hình gọi procedure nào; chân trang hiện câu `CALL`. "Em sẽ demo ngay sau đây."

### Slide 26 · Demo

Mở trình duyệt và làm theo [Live_script.md](Live_script.md). Thứ tự khối: **A (1–2) → B (3–6b) → C (7–9, 20) → A (C6, 10–14) → D (15–19) → E (21–23)**.

### Slide 27–28 · E · Tổng kết

- Đọc nhanh cột yêu cầu và cột penalties. Nói thật hai giới hạn (toàn phần, EVENT).
- "Cảm ơn thầy, nhóm em sẵn sàng trả lời câu hỏi." Để sẵn slide 29 (bảng FD) cho phần hỏi đáp.

---

## 2. Chuẩn bị trước buổi

- [ ] Build slide mới nhất; mở `slides.pdf` ở chế độ trình chiếu.
- [ ] `./sql/reset_demo.sh`, rồi chạy app, đăng nhập thử một tài khoản, rồi **reset lại** (demo phải bắt đầu từ DB mới).
- [ ] Hai cửa sổ: slide và trình duyệt (chưa đăng nhập). Workbench mở sẵn `ahamove_a2`, kèm `tests/test_1_1_a1_rules.sql` để chạy khi thầy hỏi "gõ sai luật thì sao".
- [ ] Mỗi người đọc lại phần 0 (FD) của Question.md và trả lời được F1–F20 **không nhìn đáp án**.
- [ ] Demo chạy trước ngày **31/12/2026** (bước C6 dùng đơn hẹn giờ 31/12/2026 09:00).

## 3. Nếu thiếu thời gian: demo rút gọn (★)

★1 · ★3 · ★7 · ★10 · ★12 · ★15 · ★17 · ★21 · ★22 (mỗi người ít nhất một bước).

## 4. Nếu demo lỗi

- Mở phụ lục D (slide 33–34): ảnh chụp lỗi C8, trang tài xế, danh sách Drivers.
- Chạy test SQL tương ứng trong Workbench (mỗi bước có trong `tests/test_<mục>_*.sql`, in PASS/FAIL).
- DB bị bẩn giữa chừng: `./sql/reset_demo.sh` (vài giây), rồi làm lại từ bước đầu của khối đang dở. Lưu ý các bước sau phụ thuộc đơn 110 từ bước 1.
