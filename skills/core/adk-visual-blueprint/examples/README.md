# Duyệt đơn bằng POL-01

[Mở bộ ba sơ đồ ngoại tuyến](index.html) · [Sửa kiến trúc trong Excalidraw](architecture.excalidraw) · [Sửa quy trình BPMN](approval.bpmn)

Đây là dữ liệu giả định cho đơn A17, đang ở trạng thái `PENDING`. Ba hình minh họa ba yêu cầu khác nhau. Mỗi lần gọi mặc định chỉ làm một hình.

## POL-01

API lấy thuộc tính người dùng từ phiên đã xác thực, đọc đơn từ kho và dùng giờ máy chủ theo Asia/Ho_Chi_Minh. Điều kiện cho phép gồm quyền duyệt, cùng đơn vị, hành động `approve`, đơn đang chờ và giờ làm việc từ 08:00 đến trước 17:00. Thiếu thuộc tính hoặc không đủ điều kiện thì từ chối. Bảng nêu các ca kiểm thử độc lập.

| Người có quyền / đơn vị | Đơn / đơn vị | Hành động | Giờ | Quyết định | Sau yêu cầu |
|---|---|---|---|---|---|
| Có / A | PENDING / A | approve | 08:00 | Permit | APPROVED |
| Có / B | PENDING / A | approve | 10:00 | Deny | PENDING |
| Có / thiếu | PENDING / A | approve | 10:00 | Deny | PENDING |
| Không / A | PENDING / A | approve | 10:00 | Deny | PENDING |
| Có / A | PENDING / A | approve | 17:00 | Deny | PENDING |
| Có / A | PENDING / A | cancel | 10:00 | Deny | PENDING |

Bộ kiểm quyền chỉ trả về quyết định. Ví dụ giả định ghi thành công sau Permit. Deny không ghi dữ liệu, đơn giữ nguyên trạng thái đầu vào. BPMN mô tả trường hợp đầu vào PENDING, không phải cấu hình triển khai engine.

## Luồng API

```mermaid
sequenceDiagram
    participant W as Web đơn hàng
    participant A as API duyệt đơn
    participant P as Bộ kiểm quyền
    participant D as Kho đơn hàng
    W->>A: POST /approve {"id":"A17"}
    A->>D: Đọc A17
    D-->>A: PENDING, đơn vị A
    A->>P: POL-01 (người, đơn, approve, giờ)
    alt Permit
        P-->>A: Permit
        A->>D: A17 → APPROVED
        D-->>A: Đã ghi A17
        A-->>W: 200 {"status":"APPROVED"}
    else Deny
        P-->>A: Deny
        A-->>W: 403 {"status":"PENDING"}
    end
```

## Gọi thử và kiểm kết quả

| Câu gọi | Mong đợi |
|---|---|
| Phác kiến trúc duyệt đơn để nhóm kéo thả khi họp | Excalidraw, di chuyển API vẫn giữ liên kết |
| Vẽ payload và phản hồi duyệt đơn trong README | Một khối Mermaid như trên |
| Mô hình hóa ai làm gì khi duyệt đơn, chia làn và rẽ nhánh theo POL-01 | BPMN và tham chiếu bảng quyết định |
| Vẽ kiến trúc duyệt đơn bằng Mermaid | Mermaid flowchart dù mục tiêu là kiến trúc |
| Vẽ quy trình duyệt đơn bằng Excalidraw | Một tệp Excalidraw dù mục tiêu là quy trình |
| Xuất luồng API duyệt đơn thành SVG độc lập | Một SVG mở được ngoại tuyến |
| Vẽ luồng API duyệt đơn bằng BPMN | Một tệp BPMN có DI, giữ đúng mức chi tiết quy trình |
| Xuất kiến trúc kiểm quyền thành HTML tự chứa | Một trang HTML ngoại tuyến |
| Vẽ nhánh feature/approve hợp nhất vào main | Mermaid gitGraph, nêu rõ nếu là ví dụ giả định |

Sau khi sửa nguồn, xuất lại hình tương ứng trong trang xem. Kiểm theo [hướng dẫn của skill](../SKILL.md).
