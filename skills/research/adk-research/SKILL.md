---
name: adk-research
description: |
  Nghiên cứu kỹ thuật đa cấp độ: tra cứu nhanh official docs/API, so sánh pattern/thư viện
  và trade-offs, khảo sát sâu đa nguồn (Web, GitHub, Vault, NotebookLM) và thẩm định
  paper khoa học (arXiv/PDF). Không dùng để port code repo ngoài (dùng adk-xia).
---

# Technical Research & Synthesis — adk-research

Chọn đúng độ sâu theo intent — không chạy quy trình nặng cho tra cứu nhanh:

| Nhu cầu | Chế độ | Khi nào dùng |
|---|---|---|
| Hỏi API, cú pháp, migration | **Quick Docs** | Cần docs/version mới nhất của library đang dùng |
| Chọn giải pháp / kiến trúc | **Pattern & Trade-off** | So sánh options, libraries, đánh giá trade-offs, viết ADR |
| Đánh giá công nghệ / hệ sinh thái | **Deep Multi-Source** | Khảo sát sâu từ nhiều nguồn (GitHub, Web, Vault, NotebookLM) |
| Thẩm định bài báo khoa học | **Academic Paper** | Link `arXiv`, PDF nghiên cứu hoặc chuyển công thức sang code |

---

## 1. Quick Docs (Tra cứu tài liệu & API)

1. Xác định rõ library/framework, version và scope (quickstart, API, migration, debug).
2. Ưu tiên nguồn theo thứ tự: **Context7 MCP** (nếu có) → **Official docs** → **GitHub README/Release notes** → Community (chỉ khi official thiếu).
3. Trả lời trực diện kèm code snippet ngắn, **ghi rõ version** và link tham khảo.

---

## 2. Pattern & Trade-off (So sánh & Chọn hướng)

1. Chốt constraints thực tế (tech stack, quy mô, team, existing patterns).
2. Khảo sát 2–4 options thực tế (official patterns, framework recommendations, case studies).
3. Lập bảng so sánh theo tiêu chí (`Complexity`, `Scalability`, `Maintainability`, `Risk`, `Effort`).
4. Chốt 1 lựa chọn khuyến nghị kèm **evidence + trade-offs + migration path**; tạo ADR ngắn nếu là quyết định kiến trúc lớn.

---

## 3. Deep Multi-Source (Khảo sát chuyên sâu 5 bước)

1. **Framing:** Chốt Core Question, tiêu chí lọc nguồn rác (tránh blog SEO) và trục đánh giá.
2. **Tiered Gathering:**
   - *Tầng 1:* Mã nguồn/đặc tả gốc của reference repos.
   - *Tầng 2:* Kho nội bộ (`Obsidian Vault` / `NotebookLM` nếu khả dụng).
   - *Tầng 3:* GitHub Issues, post-mortem, web (dùng `adk-web-harvest` khi cần bóc link dài).
3. **Mechanism Deconstruction:** Bóc bản chất cơ chế, tách **Signal vs Hype** và **Hidden Costs** (latency, RAM, lock-in).
4. **Adoption Matrix:** Phân loại rõ **Adopt** (lấy cơ chế ngay) / **Trial** (PoC tách biệt) / **Hold-Reject**.
5. **Provenance:** Mọi nhận định kỹ thuật gắn kèm nguồn; phân biệt **Fact** và **Đề xuất**.

---

## 4. Academic Paper (`arXiv` / PDF học thuật)

Khi gặp link `arXiv`, DOI hoặc paper AI/CS, đọc thêm [`references/paper-audit.md`](references/paper-audit.md) để thực hiện:
- **3-Pass Keshav** + **Ablation Study Check** (tìm 80% thành phần tạo hiệu năng thật).
- **Forward Citations Check** (tránh paper đã bị vượt qua/bác bỏ) + đối chiếu code tác giả.
- **Karpathy Code-Bridge** (ánh xạ ký hiệu toán sang biến/shape + reference code tối giản) và chốt `ADOPT_MECHANISM` / `EXPERIMENTAL_POC` / `REJECT_HYPE`.

---

## Guardrails

- **Zero Hallucinated APIs & Citations:** Không tự bịa API, URL, số sao GitHub hay con số benchmark chưa kiểm chứng từ nguồn thật.
- **Pragmatic & Minimal (`R-MINIMAL-CODE`):** Constraints thực tế quan trọng hơn lý thuyết; luôn ưu tiên cơ chế nhẹ nhất, không kéo dependency/abstraction thừa vào dự án.
