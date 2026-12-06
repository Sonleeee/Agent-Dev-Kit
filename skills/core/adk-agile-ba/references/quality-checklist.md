# Quality Checklist — Agile BA (INVEST, Gherkin & Traceability)

Rà soát nhanh trước khi xuất PRD, User Story và Acceptance Criteria:

## 1. Source Traceability & Defaults Gate
- [ ] Mọi yêu cầu/quyết định chính đều gắn nguồn rõ (`[User]`, `[Code: path:line]`, `[Docs]`).
- [ ] Không tự bịa KPI, deadline, số liệu hay mức ưu tiên khi người dùng chưa cung cấp.
- [ ] Các giả định chưa xác nhận được tách riêng vào mục **`Defaults Pending Sign-off`** (`D1, D2...`).

## 2. INVEST Check (cho từng User Story)

| Tiêu chí | Câu hỏi tự kiểm | Đạt? |
|---|---|---|
| **I — Independent** | Story có thể phát triển/kiểm thử độc lập hoặc nêu rõ dependency tối thiểu không? | [ ] |
| **N — Negotiable** | Mô tả giá trị nghiệp vụ thay vì khóa cứng chi tiết UI/kỹ thuật không cần thiết? | [ ] |
| **V — Valuable** | Nêu rõ *Ai* nhận *Giá trị gì* (`As a ... I want ... So that ...`)? | [ ] |
| **E — Estimable** | Đủ rõ ràng về phạm vi & business rule để Dev ước lượng được effort? | [ ] |
| **S — Small** | Đủ nhỏ để hoàn thành gọn trong 1 sprint/iteration? (Nếu lớn hơn → đề xuất split) | [ ] |
| **T — Testable** | Có tiêu chí chấp nhận cụ thể để QA viết test Pass/Fail không? | [ ] |

## 3. Acceptance Criteria (Gherkin) & Diagram
- [ ] Mỗi Story có ít nhất 1 **Happy Path** và các **Unhappy / Edge Cases** trọng yếu (empty state, quá tải, phân quyền, lỗi dữ liệu).
- [ ] Dùng đúng cấu trúc `Given` (tiền điều kiện cụ thể) — `When` (hành động kích hoạt) — `Then` (kết quả quan sát/đo lường được).
- [ ] Luồng nghiệp vụ hoặc tương tác hệ thống có sơ đồ **Mermaid** (`graph TD` / `sequenceDiagram`) đi kèm trong PRD.
