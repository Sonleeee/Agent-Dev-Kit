---
name: adk-grill-me
description: Dùng khi người dùng nói “hỏi tôi từng bước”, “phỏng vấn tôi” hoặc muốn cùng soi một phương án cụ thể xem có cần làm ngay hay có phần nào thừa. Ưu tiên skill này khi việc hỏi về nhu cầu nghiệp vụ nhằm đánh giá chính phương án đó.
---

# Phỏng vấn làm rõ phương án

## Khôi phục quyết định trước khi hỏi

- Đọc phần hội thoại liên quan và hồ sơ của cùng task nếu có, ưu tiên `Confirmed Decisions` trong `clarify-record.md` và `Rulings` trong `execution-contract.md`. Với quyết định từ task trước, xem hồ sơ hoặc ADR được dẫn chiếu cho đúng chủ đề và phạm vi. Dùng handoff để tìm nguồn khi cần tiếp tục phiên cũ.
- Nêu ngắn những quyết định đã xác nhận có ảnh hưởng đến câu hỏi kế tiếp. Dùng chúng để bỏ qua câu đã chốt và mở câu phụ thuộc. Giữ lại nguồn và phạm vi áp dụng. Đề xuất đang chờ duyệt và hành vi đọc được từ code chỉ là dữ kiện để cân nhắc.
- Áp dụng quyết định mới nhất mà người dùng đã xác nhận rõ cho cùng phạm vi. Nếu nguồn mâu thuẫn, phạm vi đã đổi hoặc hồ sơ không còn truy cập được, chỉ hỏi lại điểm có thể đổi hướng và nêu lý do. Khi người dùng đổi quyết định, cập nhật hồ sơ đang dùng và rà các quyết định phụ thuộc.
- Chỉ lưu qua phiên những quyết định đã xác nhận mà nếu quên, agent sẽ phải hỏi lại một câu có hệ quả hoặc dễ đi sai hướng. Giữ cách diễn đạt, ví dụ minh hoạ và chi tiết trình bày của buổi trao đổi trong chat. Khi cần lưu câu hỏi còn mở để tiếp tục, ghi riêng với quyết định đã chốt.

## Hỏi từng lượt

1. Nêu trong một câu mục tiêu và phương án đang được bàn. Tự kiểm tra dữ kiện có thể tra từ hội thoại, mã nguồn hoặc tài liệu liên quan. Chỉ hỏi người dùng về ý định, ưu tiên và các đánh đổi họ cần quyết định.
2. Mỗi lượt hỏi 1–2 câu có ảnh hưởng lớn nhất mà người dùng đã có đủ dữ kiện để trả lời. Để câu hỏi phụ thuộc sang lượt sau. Với mỗi câu, nêu khuynh hướng đề xuất và hệ quả ngắn gọn nếu đã đủ căn cứ. Dừng để đợi câu trả lời.
3. Sau mỗi lượt, ghi nhận ngắn gọn điều vừa chốt, cập nhật các câu hỏi còn mở và xét lại quyết định bị ảnh hưởng nếu giả định thay đổi. Giữ mặc định đề xuất ở trạng thái chưa chốt cho đến khi người dùng xác nhận.
4. Kiểm tra phần thừa bằng một tình huống cụ thể. Nếu bỏ lớp, tính năng hoặc quy trình đang bàn, yêu cầu hiện tại nào sẽ hỏng? Nếu nhu cầu thuộc tương lai, hỏi dấu hiệu thực tế nào sẽ khiến việc bổ sung đáng làm.
5. Kết thúc khi đã rõ các quyết định có thể thay đổi phạm vi, hành vi hoặc cách triển khai đáng kể. Tóm tắt điều đã chốt, phần hoãn và điều còn mở có ảnh hưởng. Cập nhật hồ sơ đang dùng nếu có. Khi cần giữ quyết định về yêu cầu hoặc phạm vi để dùng ở phiên sau, dùng `.agents/runtime/<task-id>/clarify-record.md` theo quy ước hiện có. Với quyết định triển khai, dùng mục `Rulings` nếu task có execution contract. Các phiên ngắn có thể chốt trong chat.

Ngay trong phiên đang làm, chỉ mở vòng phỏng vấn khi người dùng muốn cùng soi phương án. Một câu làm rõ cần thiết trong task thông thường có thể hỏi trực tiếp. Tiếp tục triển khai khi việc triển khai đã được giao và các quyết định chặn công việc đã được chốt.
