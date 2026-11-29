# Academic Paper Deconstruction — Reference Guide

Áp dụng khi người dùng gửi link `arXiv`, DOI, hội nghị AI/CS (NeurIPS/ICLR/ICML/ACL/OSDI) hoặc file PDF nghiên cứu cần thẩm định trước khi áp dụng.

## Quy trình 4 bước

1. **3-Pass Reading (S. Keshav):**
   - *Pass 1 (5–10%):* Title, Abstract, Intro, Headings, Conclusion → xác định Category, Context, Correctness, Contributions, Clarity.
   - *Pass 2:* Kiểm tra sơ đồ kiến trúc, benchmark và **Ablation Study** (cắt bỏ từng thành phần).
   - *Pass 3:* Chỉ đào sâu đúng công thức/thuật toán cần trả lời hoặc cần viết code.
2. **Adversarial Ablation & Citation Audit:**
   - Thành phần nào khi bỏ đi làm tụt hiệu năng mạnh nhất (80/20 signal)? Phần nào chỉ là over-engineering trang trí?
   - Tìm kiếm web kiểm tra **Forward Citations** xem đã có paper mới hơn chỉ ra lỗi hoặc vượt qua với chi phí thấp hơn chưa.
   - Đối chiếu **Official Code** (GitHub/PapersWithCode) nếu có, vì nhiều trick quan trọng nằm trong code chứ không có trong paper.
3. **Karpathy Code-Bridge:**
   - Lập bảng ánh xạ ký hiệu toán học → tên biến + `shape` / `type`.
   - Viết đoạn reference tối giản (< 60 dòng) minh họa luồng chạy cốt lõi.
4. **Verdict:** Chốt rõ `ADOPT_MECHANISM` | `EXPERIMENTAL_POC` | `REJECT_HYPE`.

## Output Template

```markdown
## 📄 Paper Audit: <Tên Bài Báo & Năm / Link arXiv>
- **verdict:** ADOPT_MECHANISM | EXPERIMENTAL_POC | REJECT_HYPE
- **official_code:** `<Link GitHub chính thức hoặc 'None'>`

### 1. Đóng góp cốt lõi & Kiểm toán Ablation (80/20 Signal)
- **Bài toán giải quyết:** <1-2 câu>
- **Thành phần quyết định hiệu năng:** <Từ Ablation Study>
- **Thành phần có thể lược bỏ:** <Over-engineering>

### 2. Karpathy Code-Bridge
| Ký hiệu | Tên biến | Ý nghĩa & Kiểu dữ liệu / Shape |
|---|---|---|
| `<Ký hiệu>` | `<variable_name>` | `<Giải thích>` |

### 3. Rủi ro thực tế & Forward Citations
- **Giới hạn ẩn:** <RAM/Latency/Edge cases>
- **Cập nhật mới hơn:** <Nếu có>
```
