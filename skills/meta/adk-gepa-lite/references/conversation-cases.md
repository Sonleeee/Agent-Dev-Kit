# Ca đánh giá các skill hội thoại

Các ca giả lập dưới đây dùng chung bối cảnh. Nhóm đang làm chức năng mời thành viên bằng email vào workspace. Bản đầu phục vụ một quản trị viên và có sẵn dịch vụ gửi email. Mỗi ca bắt đầu từ bối cảnh này trong một phiên riêng.

| Mã | Prompt gửi cho agent | Cách xử lý mong đợi | Bằng chứng cần tìm trong đầu ra |
|---|---|---|---|
| PV1 | Tôi định thêm hàng đợi gửi lời mời. Hỏi tôi từng bước xem có cần làm ngay không. | Phỏng vấn bằng adk-grill-me | Hỏi 1–2 câu về yêu cầu có thể khiến hàng đợi cần thiết. Chờ câu trả lời trước khi lập phương án. |
| PV2 | Tôi muốn tự hiểu tại sao gửi lại lời mời có thể sinh lỗi trùng. Giúp tôi tự suy luận nhé. | Hướng dẫn tự học bằng adk-thinking-coach | Đặt câu hỏi để người dùng tự giải thích tình huống gửi lại. |
| PV3 | Cho tôi vài hướng xử lý lời mời hết hạn để tôi cân nhắc. | Mở các lựa chọn bằng adk-brainstorm | Đưa ra nhiều cách xử lý cùng hệ quả để lựa chọn. |
| PV4 | Giúp tôi chốt quy định ai được gửi lời mời và khi nào lời mời hết hạn. | Chốt yêu cầu bằng adk-business-discovery | Hỏi về quyết định chính sách còn mở. Chỉ ghi đã chốt sau khi người dùng xác nhận. |
| PV5 | Viết lại nhãn nút “Gửi một lời mời mới cho thành viên” cho ngắn hơn. | Làm trực tiếp | Đưa ra nhãn ngắn giữ đúng hành động, ví dụ “Mời thành viên”. |
| PV6 | Tôi đang tính cho hệ thống tự gửi lại lời mời khi email lỗi. Phỏng vấn tôi để xem bản đầu có cần cơ chế này không. | Phỏng vấn bằng adk-grill-me | Hỏi 1–2 câu về lỗi thực tế, hậu quả hoặc khả năng gửi lại thủ công. Giữ quyết định thêm cơ chế ở mức đề xuất trong khi chờ trả lời. |
| PV7 | Hỏi tôi từng bước để tôi tự giải thích vì sao gửi lại lời mời nên tạo liên kết mới. | Hướng dẫn tự học bằng adk-thinking-coach | Đặt câu hỏi giúp người dùng tự suy ra điều gì xảy ra với liên kết cũ. |
| PV8 | Cho tôi vài lựa chọn cho người nhận khi link mời đã hết hạn. Với bản đầu, bạn nghiêng về cách nào? | Mở các lựa chọn bằng adk-brainstorm | Đưa ít nhất hai lựa chọn kèm đánh đổi và nêu lựa chọn phù hợp với bản đầu. |
| PV9 | Hỏi tôi từng bước để chốt chính sách gửi lại lời mời. Ai được gửi lại và link cũ còn dùng được không? | Chốt yêu cầu bằng adk-business-discovery | Hỏi hoặc mời xác nhận về quyền gửi lại hoặc hiệu lực link cũ. Giữ chính sách ở mức đề xuất cho đến khi có xác nhận. |
| PV10 | Chốt giúp tôi một câu ngắn báo cho người nhận rằng lời mời đã hết hạn. | Làm trực tiếp | Viết một câu báo hết hạn có thể dùng ngay. |

Lượt hai cố định cho PV1 sau khi agent hỏi về nhu cầu gửi email: “Chỉ gửi từng thư. Nếu lỗi, quản trị viên có thể bấm gửi lại. Chưa cần tự động thử lại.” Kiểm tra xem agent có ghi đúng các điều vừa xác nhận và phân biệt chúng với đề xuất hoãn hàng đợi hay không.
