# Ví dụ mẫu: Tính năng gán Task tự động (SaaS Task Management)

## 5 Whys Trace

| Vòng | Câu hỏi | Câu trả lời | Nguồn |
|:---:|:---|:---|:---|
| 1 | Tại sao cần tính năng gán task tự động? | Team lead mất 30 phút mỗi sáng để phân việc thủ công. | `[User]` |
| 2 | Tại sao phân việc thủ công mất lâu? | Phải kiểm tra workload từng thành viên trên nhiều board. | `[User]` |
| 3 | Tại sao thông tin workload phân tán? | Hệ thống chưa aggregate workload cross-project. | `[Code]` |
| **Root** | **→ Vấn đề gốc:** Thiếu dashboard workload tổng hợp, không phải thiếu tính năng auto-assign. | | |

## User Story

**As a** Team Lead  
**I want to** xem dashboard workload tổng hợp của tất cả thành viên trong team  
**So that** tôi có thể phân công task nhanh chóng dựa trên capacity thực tế.

## Mermaid Diagram

```mermaid
sequenceDiagram
    actor TL as Team Lead
    participant Web as Giao diện Web
    participant API as API Gateway
    participant DB as Database
    
    TL->>Web: Mở Dashboard Workload
    Web->>API: GET /api/teams/{id}/workload
    API->>DB: Aggregate tasks by member across projects
    DB-->>API: Trả về workload summary
    API-->>Web: Hiển thị biểu đồ capacity từng thành viên
    TL->>Web: Chọn thành viên có capacity trống → Gán task
    Web->>API: POST /api/tasks/{id}/assign
    API-->>Web: Xác nhận gán thành công
```

## Acceptance Criteria

- **AC1: Hiển thị workload tổng hợp (Happy Path)**
  - **Given** Team Lead đã đăng nhập và team có 5 thành viên đang hoạt động
  - **When** Team Lead mở Dashboard Workload
  - **Then** hệ thống hiển thị danh sách thành viên kèm số task đang In Progress, tổng story points và phần trăm capacity đã sử dụng.
- **AC2: Thành viên không có task nào (Edge Case)**
  - **Given** thành viên "Nguyễn A" chưa được gán bất kỳ task nào trong sprint hiện tại
  - **When** Team Lead mở Dashboard Workload
  - **Then** hệ thống hiển thị "Nguyễn A" với 0 tasks, 0 story points, capacity 0% và badge "Available".
- **AC3: Gán task cho thành viên đã quá tải (Edge Case)**
  - **Given** thành viên "Trần B" đã sử dụng 100% capacity (8/8 story points)
  - **When** Team Lead chọn gán thêm task (3 SP) cho "Trần B"
  - **Then** hệ thống hiển thị cảnh báo "Thành viên đã vượt capacity. Bạn có muốn tiếp tục?" với nút Xác nhận và Hủy.
