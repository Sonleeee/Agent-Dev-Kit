---
name: adk-agile-ba
description: |
  Kỹ năng Agile BA/PO phục vụ phân tích yêu cầu thô để lập PRD, tính điểm RICE,
  bẻ Epic thành User Stories chuẩn INVEST và AC Gherkin (Given-When-Then).
  Tích hợp kỹ thuật 5 Whys Elicitation để bóc tách yêu cầu tiềm ẩn.
  Minh họa PRD theo định dạng được yêu cầu và mục đích sử dụng.
---

# Agile Business Analysis — adk-agile-ba

## 🎯 Mục tiêu
Giúp PO/BA tự động hóa quá trình phân tích nghiệp vụ, làm mịn yêu cầu thô từ khách hàng thành các tài liệu kỹ thuật sẵn sàng bàn giao cho đội ngũ Phát triển (Dev) và Kiểm thử (QA).

---

## ⚙️ Quy Trình Thực Thi Của Agent

### Bước 1: Tiếp nhận, Kiểm tra Khoảng trống & Thử thách yêu cầu

1. **Nhận yêu cầu thô** từ khách hàng / stakeholder.
2. **Map 5 lớp BABOK & Known/Unknown:** Rà nhanh thông tin từ prompt, `AGENTS.md` và `.agents/context/` theo 5 lớp (`Business` → `Stakeholder` → `Solution/Functional` → `Non-Functional/Constraints` → `Transition/Impact`). Tách rõ `Known` (kèm nguồn) vs `Unknown` — **không hỏi lại** điều đã có trong `Known`.
3. **Kiểm tra Solution Bias:** Xác định xem user đang mô tả *vấn đề cần giải quyết*
   hay đang đề xuất *một giải pháp cụ thể có sẵn trong đầu*.
   - Nếu là giải pháp → Hỏi ngược: *"Vấn đề gốc mà bạn đang cố giải quyết là gì?"*
4. **Chạy vòng lặp 5 Whys** (tối đa 5 vòng, dừng sớm nếu các lớp trọng yếu đã rõ):
   - Vòng 1: *"Tại sao tính năng này cần thiết?"* → Xác định giá trị nghiệp vụ.
   - Vòng 2: *"Tại sao quy trình hiện tại chưa đáp ứng?"* → Lộ pain point gốc.
   - Vòng 3: *"Tại sao pain point này chưa được xử lý?"* → Lộ ràng buộc kỹ thuật/tổ chức.
   - Vòng 4–5: Đào sâu thêm nếu câu trả lời vẫn mơ hồ hoặc chứa giả định ngầm.
5. **Đánh giá rủi ro nghiệp vụ theo domain & Truy vết nguồn:**
   - Đọc `AGENTS.md` và `.agents/context/` để hiểu domain-specific risks (dữ liệu, quy trình, compliance).
   - Gắn nguồn cho từng quyết định (`[User]`, `[Code: path:line]`, `[Docs]`) và tách các giả định chưa xác nhận vào mục **`Defaults Pending Sign-off`** trước khi viết spec/code.

### Bước 2: Thiết lập PRD & Phác thảo Quy trình
*   Tạo tài liệu PRD (Product Requirements Document).
*   Minh họa PRD theo `adk-visual-blueprint`. Ưu tiên định dạng được yêu cầu. Mặc định một sơ đồ, nhúng Mermaid cho luồng ngắn trong Markdown hoặc liên kết nguồn BPMN khi cần phân vai và mô hình hóa quy trình. Dùng Excalidraw cho thảo luận kéo thả, SVG/HTML để xem độc lập.
*   Khi có ABAC, dẫn từ bước kiểm quyền sang bảng quyết định theo mã chính sách. Viết AC riêng cho kết quả phân quyền và trạng thái sau xử lý.

### Bước 3: Tính điểm RICE để ưu tiên tính năng
Lập bảng tính RICE Score cho các tính năng đề xuất:
$$RICE = \frac{Reach \times Impact \times Confidence}{Effort}$$
*   **Reach (Mức độ tiếp cận):** Số người dùng hoặc số giao dịch/tháng.
*   **Impact (Mức độ tác động):** Điểm từ 0.25 (Thấp) đến 3 (Rất cao).
*   **Confidence (Độ tin cậy):** Điểm phần trăm từ 50% đến 100%.
*   **Effort (Công sức triển khai):** Tính bằng Man-months.

### Bước 4: Viết User Story chuẩn INVEST & AC Gherkin
Bẻ Epic thành các User Stories nguyên tử:
*   **INVEST Check:** Đảm bảo đủ 6 tiêu chí (Independent, Negotiable, Valuable, Estimable, Small, Testable). Nếu story quá lớn, đề xuất tách nhỏ.
*   **Acceptance Criteria (AC):** Viết theo định dạng **Gherkin (Given-When-Then)** cho cả Happy Path và Unhappy/Edge Cases.
*   **Tự kiểm & Mẫu tham chiếu (Progressive Disclosure):**
    - Mở [`references/quality-checklist.md`](references/quality-checklist.md) để tự kiểm INVEST, Gherkin và Source Traceability trước khi xuất tài liệu.
    - Chỉ mở [`references/examples.md`](references/examples.md) khi cần tham chiếu format ví dụ mẫu.
