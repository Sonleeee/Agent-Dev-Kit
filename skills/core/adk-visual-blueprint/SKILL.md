---
name: adk-visual-blueprint
description: Vẽ, sửa hoặc xuất sơ đồ kiến trúc, luồng dữ liệu/API, Git, trạng thái, ERD, quy trình và điểm kiểm quyền ABAC. Hỗ trợ Excalidraw, Mermaid, BPMN 2.0, SVG/HTML.
---

# Visual Blueprint & Data Architecture — adk-visual-blueprint

## Chọn đầu ra

1. Tôn trọng định dạng người dùng chỉ định, kể cả khi khác gợi ý dưới đây. Khi chỉnh sơ đồ, giữ định dạng nguồn nếu không được yêu cầu chuyển đổi. Phân biệt nguồn với bản xem, ví dụ “Mermaid xuất SVG” cần cả hai. Không đổi đuôi tệp để giả lập chuyển đổi.
2. Nếu chưa chỉ định, chọn **một sơ đồ** theo mục đích chính. Phân biệt rẽ nhánh nghiệp vụ với lịch sử nhánh Git. Chỉ làm nhiều bản khi được yêu cầu. Hỏi khi các ràng buộc xung đột làm thay đổi kết quả.

| Nhu cầu | Định dạng mặc định | Nguồn và mẫu |
|---|---|---|
| Kiến trúc hệ thống, phác kiến trúc, họp, kéo thả, cùng chỉnh | Excalidraw | [Tệp .excalidraw](examples/architecture.excalidraw) |
| Luồng dữ liệu, API, payload, README, luồng ngắn trong Markdown | Mermaid | [Khối mermaid](examples/README.md#luồng-api) hoặc `.mmd`, dùng `sequenceDiagram` cho thứ tự gọi, `flowchart` cho luồng |
| Lịch sử Git, nhánh Git, hợp nhất vào main | Mermaid | `gitGraph` trong Markdown hoặc `.mmd`. Đối chiếu lịch sử thật khi có yêu cầu, ghi rõ nếu giả lập |
| Quy trình nghiệp vụ, ai làm gì, phân vai, chia làn và rẽ nhánh | BPMN | [XML .bpmn 2.0 kèm DI](examples/approval.bpmn) |
| Xem độc lập, blueprint bốn tầng, trạng thái hoặc ERD chưa chọn định dạng | SVG/HTML | SVG tự chứa, HTML nếu cần tương tác hoặc được chỉ định |

3. Lấy tác nhân, điều kiện, payload và trạng thái từ yêu cầu hoặc nguồn đã xác minh. Phân biệt giả định với sự kiện. Dùng dữ liệu mẫu đã loại bí mật. Tư vấn lựa chọn kiến trúc thuộc `adk-system-architect`, PRD thuộc `adk-agile-ba`.
4. Bàn giao nguồn có thể sửa, nêu công cụ đã kiểm và giới hạn. Nếu thiếu renderer, giữ nguồn đúng định dạng, ghi rõ chưa kết xuất. Không gửi nội dung lên dịch vụ ngoài để xem thử.

## Kiểm theo định dạng

- **Excalidraw** — mở JSON trong editor. Mỗi khối, nhãn, mũi tên là phần tử chỉnh được. Kiểm ID duy nhất, `containerId` của nhãn, `startBinding`/`endBinding` và `boundElements` hai chiều. Đổi nhãn, kéo khối, lưu và mở lại. Xác nhận đầu dây di chuyển theo khối và không che chữ.
- **Mermaid** — parse và render chính khối nguồn bằng renderer tương thích nơi nhận. Kiểm SVG có nhãn, payload, phản hồi, nhánh lỗi hoặc lịch sử nhánh đúng. Ghi tên và phiên bản renderer, phân biệt với kiểm thử trực tiếp trên host.
- **BPMN 2.0** — mô hình hóa start, task, gateway, end theo nghiệp vụ. Dùng lane cho vai trò, sequence flow trong pool, message flow giữa các pool. ID duy nhất, tham chiếu hợp lệ. DI gồm plane, shape với bounds và edge với waypoint. Import vào modeler, sửa, lưu, mở lại, kiểm cảnh báo, lần theo từng đường đến trạng thái cuối. Tách kiểm tra modeler với chạy engine.
- **ABAC** — BPMN chỉ thể hiện bước kiểm quyền và nhánh theo kết quả. Liên kết mã chính sách tới [bảng quyết định](examples/README.md#pol-01) thể hiện chủ thể, tài nguyên, hành động, môi trường, kết quả và cách xử lý khi thiếu thuộc tính. Permit cho phép thực hiện bước tiếp theo. Kiểm riêng tác động lên dữ liệu. Nếu chỉ hỏi logic quyền, trả bảng thay vì tự thêm quy trình.

## Bốn góc nhìn dữ liệu

Chọn nội dung phù hợp với câu hỏi, độc lập với định dạng bên trên.

### Dạng 1: 4-Layer Service Blueprint (Khuyên dùng cho tính năng mới)
Phân rã một nghiệp vụ thành 4 tầng rõ rệt:

1. **User Action / Touchpoint Layer:** Người dùng thao tác màn hình nào, nhập vào những form field gì.
2. **Business Rules & Validation Layer:** Điều kiện logic cần thỏa mãn trước khi xử lý (Validation, Authorization).
3. **Service & API Layer (Data in Transit):** Endpoint được gọi (`POST /api/v1/...`), kèm mẫu Payload JSON rút gọn.
4. **Data Persistence Layer (Data at Rest):** Bảng CSDL bị ảnh hưởng (`INSERT`/`UPDATE`) và trạng thái (`status = PENDING_PAYMENT`).

---

### Dạng 2: Data-rich Sequence (Khuyên dùng cho tích hợp API/Microservices)
Sơ đồ tương tác tuần tự giữa các bên (Client $\leftrightarrow$ Gateway $\leftrightarrow$ Service $\leftrightarrow$ Database $\leftrightarrow$ 3rd Party), nhưng tại mỗi mũi tên **bắt buộc ghi chú Schema hoặc Payload**:

```text
Client ────────── POST /orders { items, voucherCode } ──────────> OrderService
OrderService ──── SELECT balance FROM wallets WHERE user_id ───> Database
OrderService <─── Result: { balance: 500000 } ────────────────── Database
OrderService ──── Publish Event: OrderCreatedEvent(id, items) ─> Kafka/Broker
```

---

### Dạng 3: Entity State Machine (Khuyên dùng cho Quản lý Vòng đời Dữ liệu)
Trực quan hóa sự biến đổi trạng thái của các thực thể cốt lõi trong hệ thống:
$$\text{DRAFT (Nháp)} \xrightarrow[\text{User Submit}]{\text{Validate OK}} \text{PENDING (Chờ duyệt)} \xrightarrow[\text{Admin Approve}]{\text{Ghi sổ kế toán}} \text{ACTIVE (Hiệu lực)} \xrightarrow[\text{User Cancel}]{\text{Hoàn tiền}} \text{VOID (Hủy)}$$

---

### Dạng 4: ERD Data Model (Khuyên dùng khi thay đổi Schema Database)
Mô tả các thực thể dữ liệu với định dạng bảng rõ ràng:
- Tên bảng (Entity Name).
- Danh sách cột: Tên trường, Kiểu dữ liệu (`UUID`, `VARCHAR`, `DECIMAL`, `BOOLEAN`), Ràng buộc (`PK`, `FK`, `NOT NULL`).
- Mũi tên liên kết quan hệ ($1-1$, $1-N$, $N-N$).

---

## 🎨 Quy Chuẩn Thẩm Mỹ & Kỹ Thuật SVG / HTML

Bản SVG/HTML do agent tự vẽ phải tuân thủ chuẩn thẩm mỹ **Editorial Design** (không bóng mờ mờ mịt, không màu sắc lòe loẹt):

1. **Bảng màu chuẩn mực:**
   - Nền: Sáng (`#FFFFFF`) hoặc Tối nhẹ (`#0F172A`).
   - Khối dịch vụ: Viền mảnh (`stroke="#E2E8F0"` hoặc `stroke="#334155"`), bo góc `rx="6"`.
   - Màu nhấn (Accent): Chỉ dùng màu nổi bật (Xanh dương, Hổ phách, Ngọc lục bảo) cho 1–2 điểm trọng tâm người đọc cần chú ý trước tiên.
2. **Typography SVG:**
   - Font: `font-family="system-ui, -apple-system, sans-serif"`.
   - Phân cấp: Tiêu đề node `font-size="13" font-weight="600"`, nhãn dữ liệu/payload `font-size="11" font-family="monospace"`.
3. **Tính độc lập & Nhẹ nhàng:**
   - Toàn bộ sơ đồ gói gọn trong một file `.svg` hoặc `.html` thuần (Inline SVG + CSS tối giản).
   - Tự động co giãn theo khung nhìn (`viewBox="0 0 1000 600"` và `width="100%"`).
   - Không nạp bất kỳ thư viện JS bên ngoài nào (Zero CDNs, Zero bundle size).

---

## Lưu và bàn giao

- Với minh họa hỏi đáp, trả trực tiếp hoặc dùng scratch của host. Với tài liệu dự án cần lưu, dùng đường dẫn được chỉ định hoặc `docs/architecture/<nghiệp-vụ>.<đuôi>`. Nhúng Mermaid ngay trong tài liệu nếu phù hợp.
- Liên kết từ board, kế hoạch, PRD hoặc báo cáo liên quan khi có yêu cầu. Chỉ đưa bản xem riêng khi cần, kiểm mở ngoại tuyến và đường dẫn tương đối.
- [Ví dụ duyệt đơn và các câu gọi](examples/README.md) · [Xem ba bản xuất](examples/index.html). Chỉ đọc mẫu cần dùng.
