---
name: adk-business-discovery
description: Làm rõ mục tiêu, phạm vi và chốt chính sách hoặc yêu cầu nghiệp vụ còn mở. Khi người dùng muốn được hỏi từng bước để xem một phương án cụ thể có đáng làm ngay, chọn adk-grill-me. Không kích hoạt cho brainstorm hay task code đã rõ.
---

# Business Discovery

## Mục tiêu

Chốt vấn đề và các quyết định nghiệp vụ cần thiết để người dùng hoặc coding agent
có thể chọn hướng tiếp theo. Đây là skill discovery riêng, không phải cổng bắt buộc
trước mọi lần implement.

## Khong can project context

Skill này có thể chạy từ mô tả của người dùng, nhưng chỉ kích hoạt khi cần discovery.

## Cách làm

### 1. Chốt vấn đề, BABOK Gaps & Premise Challenge

Viết lại vấn đề bằng 1–2 câu. Trước khi bàn giải pháp hoặc đặt câu hỏi:
- Kiểm tra nhanh xem yêu cầu đang mô tả **nỗi đau gốc (pain)** hay chỉ là một **tính năng bề mặt**.
- **Bảng kiểm 5 lớp BABOK & Known/Unknown:** Rà thông tin đã có (từ prompt, `AGENTS.md`, code/docs) theo 5 lớp (`Business` → `Stakeholder` → `Solution/Functional` → `Non-Functional/Constraints` → `Transition/Impact`), đánh dấu `Full / Partial / Empty` và tách rõ `Known` vs `Unknown`.
- **Cấm hỏi lại điều đã có trong `Known`.** Khi bài toán còn rộng hoặc có lớp `Partial / Empty`, chọn từ **6 Câu hỏi Ép Thực Tế (6 YC Forcing Questions)** tối đa 3 câu có thể đổi phạm vi, hành vi hoặc tiêu chí chấp nhận. Mỗi lượt hỏi 1–2 câu đã đủ dữ kiện, ưu tiên quyết định có thể mở các câu hỏi khác. Tự tra dữ kiện có thể kiểm chứng và chỉ mở câu hỏi phụ thuộc sau khi chốt quyết định trước đó:
1. **Demand Reality:** Ai đang thực sự cần điều này ngay bây giờ và bằng chứng là gì?
2. **Status Quo:** Hiện tại người dùng đang làm thủ công hoặc dùng workaround gì để giải quyết?
3. **Desperate Specificity:** Kịch bản cụ thể nhất mà giải pháp hiện tại làm họ thất vọng là gì?
4. **Narrowest Wedge:** Nhát cắt nhỏ nhất (MVP) có thể bàn giao ngay để tạo giá trị thực là gì?
5. **Observation & Surprise:** Có hành vi thực tế nào của người dùng khác với giả định ban đầu không?
6. **Future-Fit:** Quyết định này mở đường hay khóa chặt hướng phát triển tiếp theo của hệ thống?

### 2. Phạm vi & 4 Chế độ Co Giãn (4 Cognitive Scope Modes)

Xác định rõ:
- **In-scope** & **Out-of-scope**
- Khi cần chốt tư thế triển khai với người dùng, đề xuất 1 trong **4 Chế độ Phạm vi**:
  - `Scope Expansion` (Mở rộng tìm giải pháp 10-sao toàn diện).
  - `Selective Expansion` (Giữ lõi, chỉ thêm 1–2 điểm nhấn giá trị cao).
  - `Hold Scope` (Khóa chặt phạm vi hiện tại, tập trung độ bền và chất lượng tối đa).
  - `Scope Reduction` (Cắt gọt tối đa về đúng *Narrowest Wedge / MVP*).

### 3. Rủi ro, ràng buộc & Mặc định cần chốt

- Liệt kê các rủi ro, ràng buộc và edge case nghiệp vụ đáng kể.
- Mọi giả định tạm đề xuất mà người dùng chưa xác nhận phải tách riêng thành mục **`Defaults Pending Sign-off` (`D1, D2...`)**; không tự đưa vào spec/code khi chưa được chốt.
- Khi người dùng yêu cầu chốt chính sách và một quyết định vẫn đang chờ duyệt, kết thúc lượt bằng câu hỏi trực tiếp để họ xác nhận hoặc chọn phương án khác. Chỉ ghi quyết định là đã chốt sau khi người dùng xác nhận.

### 4. Truy vết nguồn & Câu hỏi còn mở

- Gắn nguồn rõ cho từng quyết định đã chốt (`[User]`, `[Code: path:line]`, `[Docs]`) để không trộn suy đoán của agent với điều đã xác nhận.
- Sau mỗi lượt, ghi ngắn phần vừa chốt và cập nhật câu hỏi còn mở. Nếu đã dùng `clarify-record.md`, cập nhật cùng hồ sơ đó. Không ép user phải qua bước lập kế hoạch riêng (`adk-solution-planning`) nếu họ đã yêu cầu làm luôn và không còn quyết định cần họ chốt.

### 5. Ảnh hưởng kỹ thuật nếu đã biết

Chỉ đánh dấu trạng thái API/data contract nếu thông tin đã có:

- `Yes`
- `No`
- `Unknown`

## Đầu ra

Trình bày gọn trong hội thoại. Tạo hoặc cập nhật file tại `.agents/runtime/<task-id>/clarify-record.md` theo template `templates/clarify-record.md.template` khi người dùng yêu cầu artifact, task cần lưu quyết định, hoặc trao đổi discovery kéo dài nhiều lượt (làm bộ nhớ neo để tránh trôi ngữ cảnh).

## Guardrails

- Không tạo plan kỹ thuật chi tiết.
- Không mở rộng thành analysis dài.
- Không kích hoạt chỉ vì task code còn vài chi tiết có thể giả định an toàn.
- Brainstorm ý tưởng thuộc `adk-brainstorm`; PRD/Epic/Stories thuộc `adk-agile-ba`.
