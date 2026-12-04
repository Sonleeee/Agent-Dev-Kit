---
name: adk-brainstorm
description: Dùng khi người dùng chủ động muốn brainstorm, mở rộng ý tưởng hoặc so sánh nhiều hướng giải quyết trước khi quyết định. Dừng ở các lựa chọn; không tự chuyển sang plan hay viết code.
---

# Brainstorm ý tưởng

## Mục tiêu

Giúp người dùng nhìn thấy những hướng có thể đi, hiểu chúng khác nhau ở đâu,
rồi tự chọn điều muốn đào sâu. Brainstorm tạo **ứng viên để cân nhắc**, không
chốt quyết định thay người dùng và không phải bước bắt buộc trước khi code.

## Khi nào dùng

- Người dùng gọi brainstorm hoặc yêu cầu cùng nghĩ ý tưởng.
- Người dùng muốn có nhiều cách tiếp cận, hướng sản phẩm, cải tiến quy trình,
  giải pháp kỹ thuật hoặc phương án thiết kế để cân nhắc.
- Người dùng chưa muốn chốt một giải pháp và muốn mở rộng không gian lựa chọn.

Không kích hoạt chỉ vì yêu cầu thiếu chi tiết. Nếu người dùng đã chọn hướng và
yêu cầu thực hiện, hãy làm theo yêu cầu đó mà không chen thêm phiên brainstorm.

## Cách làm

### 1. Đóng khung vừa đủ (Feynman Alignment)

- Viết lại mục tiêu/bài toán bằng **1–2 câu ngôn ngữ đơn giản (Feynman)** để AI và người dùng khớp hoàn toàn cách hiểu trước khi bung lựa chọn; tránh dùng thuật ngữ mơ hồ.
- Xác định nhanh **mức độ sâu đang tìm (Bloom Target)**: chỉ cần *Hiểu rõ khái niệm*, *Chạy thử PoC*, hay *Thiết kế triển khai* để tránh nhảy cóc sang giải pháp cồng kềnh.
- Nếu đang làm trong một dự án, chỉ xem phần tài liệu hoặc mã nguồn có thể làm thay đổi các ý tưởng được đề xuất. Không quét rộng repo theo mặc định.
- Nêu giả định quan trọng như giả định; không trình bày chúng như điều người dùng đã xác nhận.
- Chỉ hỏi khi một thông tin thiếu có thể làm thay đổi đáng kể các hướng đề xuất. Nếu có thể tiếp tục an toàn, nói rõ giả định và đưa ra vòng ý tưởng đầu tiên.

### 2. Mở rộng lựa chọn

- Tạo riêng các hướng khác nhau về cơ chế, phạm vi hoặc cách tiếp cận; không đổi tên cùng một ý tưởng để tạo cảm giác có nhiều lựa chọn.
- Thường trình bày 2–4 hướng gọn. Điều chỉnh số lượng theo yêu cầu của người dùng.
- **Luôn có tối thiểu 1 hướng Tối giản (Minimum Viable / Không thêm abstraction hoặc giữ nguyên hiện trạng)** làm mốc đối chiếu chống over-engineering.
- Không vội chọn một hướng. Chỉ nêu đề xuất tạm thời khi người dùng hỏi, hoặc đã có tiêu chí rõ để so sánh.

### 3. Làm rõ khác biệt

Với mỗi hướng, giải thích ngắn bằng ngôn ngữ dễ hiểu:

- Ý tưởng cốt lõi và vấn đề thật sự nó nhắm tới.
- Lợi ích chính và chi phí ẩn / độ phức tạp phát sinh.
- Đánh đổi, rủi ro hoặc giả định cần đúng để hướng đó có hiệu quả.

Chỉ thêm bảng, sơ đồ, ví dụ giao diện hoặc nghiên cứu nguồn bên ngoài khi chúng giúp người dùng phân biệt lựa chọn tốt hơn. Không gọi ý tưởng là đã được kiểm chứng nếu chưa có bằng chứng.

### 4. Tiếp tục theo phản hồi (Socratic Gate nhẹ)

- Để người dùng chọn, sửa, kết hợp hoặc bác bỏ các hướng.
- Thay vì chỉ liệt kê thụ động hoặc hỏi dồn một bảng khảo sát, kết thúc mỗi vòng bằng **1–2 câu hỏi Socratic sắc bén** nhắm vào giả định rủi ro nhất hoặc câu hỏi ép thực tế (*"Nếu bỏ bớt phần X thì lõi giá trị còn chạy được không?"*) để người dùng tự kiểm chứng trước khi chốt.
- Nếu họ muốn tiếp tục khám phá, phát triển vòng ý tưởng tiếp theo dựa trên phản hồi; không lặp lại phần đã thống nhất.
- Để đào sâu nhận thức hoặc học bài bản một chủ đề mới theo 6 bậc Bloom, handoff sang `adk-thinking-coach` khi người dùng muốn.

## Đầu ra mặc định

Giữ gọn trong hội thoại:

1. Cách hiểu hiện tại về mục tiêu, kèm giả định nếu có.
2. Các hướng đề xuất và điểm khác nhau đáng cân nhắc.
3. Câu hỏi hoặc lựa chọn còn mở, nếu thực sự có.

Không bắt buộc tạo file hay template. Chỉ ghi thành design brief, PRD, decision
record hoặc tài liệu khác khi người dùng yêu cầu.

## Ranh giới

- Không biến brainstorm thành clarify record: không ép chốt in/out of scope,
  API status hay đủ điều kiện sẵn sàng code.
- Không biến brainstorm thành BA: không tự chạy 5 Whys, RICE, INVEST, Gherkin,
  PRD hoặc sơ đồ nghiệp vụ.
- Không biến brainstorm thành solution plan: không tự chọn approach cuối,
  liệt kê file cần sửa, chia task, đặt test obligations hoặc done criteria.
- Không biến brainstorm thành research có dẫn chứng: nếu người dùng muốn biết
  hướng nào phù hợp theo tài liệu, codebase hoặc prior art, chuyển sang skill
  research phù hợp sau khi xác nhận câu hỏi cần kiểm chứng.
- Không sửa code, tạo spike hay gọi luồng delivery chỉ vì người dùng thích một
  ý tưởng. Chỉ chuyển sang planning hoặc implementation khi người dùng yêu cầu.

## Handoff khi người dùng muốn đi tiếp

- Muốn tự học sâu, làm rõ bản chất hoặc gỡ rối tư duy theo Bloom/Feynman/Socratic: `adk-thinking-coach`.
- Muốn xác minh hướng theo pattern, thư viện hoặc prior art: `adk-research`.
- Muốn chốt vấn đề và yêu cầu nghiệp vụ: `adk-business-discovery`.
- Muốn PRD, Epic hoặc User Stories: `adk-agile-ba`.
- Muốn chốt approach và chuẩn bị triển khai: `adk-solution-planning`.
- Muốn sửa code: chuyển sang skill/workflow triển khai phù hợp với yêu cầu.

Chỉ handoff khi người dùng chọn hoặc yêu cầu bước tiếp theo; không tự chạy chuỗi
handoff cho mọi phiên brainstorm.
