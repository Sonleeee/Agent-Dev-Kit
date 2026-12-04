---
name: adk-test-authoring
description: Viết hoặc mở rộng automated tests khi người dùng yêu cầu test authoring, tìm coverage gap, hoặc bổ sung test cho một module. Không thay thế TDD trực tiếp trong task implement thông thường.
---

# Test authoring

## Cách làm

1. Xác định behavior cần bảo vệ và convention test đang dùng trong repo.
2. **The Beyoncé Rule ("Nếu hành vi đó quan trọng, phải đặt một bài test tự động lên nó"):**
   Ưu tiên bảo vệ các bất biến nghiệp vụ cốt lõi, happy path quan trọng, boundary/error path
   liên quan và regression đã biết. Không tạo quota hoặc test cho mọi tổ hợp input.
3. **Ưu tiên DAMP hơn DRY trong Unit Test (Descriptive And Meaningful Phrases over DRY):**
   Viết từng bài test nhỏ, độc lập, tự chứa đầy đủ ngữ cảnh `Arrange-Act-Assert` để khi
   test đỏ có thể đọc hiểu ngay tại chỗ; dùng fixture/factory đơn giản hiện có nhưng tuyệt
   đối không gom chung helper/vòng lặp/if-else phức tạp bên trong code test khiến bài test
   mất tính tường minh.
4. Chạy test mục tiêu nếu môi trường cho phép. Chỉ mở rộng sang suite lớn hơn khi
   thay đổi hoặc yêu cầu cần thiết.
5. Báo test nào đã thêm, lệnh đã chạy, kết quả và giới hạn còn lại.

## Khi task là TDD

Nếu user đang yêu cầu implementation behavior mới, coding agent nên viết một test
đại diện trước, xác nhận RED, implement tối thiểu để GREEN rồi refactor khi cần.
Không tạo handoff sang tester hoặc gọi workflow riêng cho từng vòng.

### Invariant-Driven TDD & Proof of Tooth (Áp dụng theo mức rủi ro)

Chỉ bật cho logic chạm **tiền/quota, phân quyền/bảo mật, state machine, dữ liệu không được mất, hoặc concurrency** (task UI/CRUD đơn giản vẫn chạy TDD gọn bình thường):

1. **Bước RED bảo vệ bất biến:** Ngoài 1 happy-path đại diện, thêm test cho **bất biến nghiệp vụ** (property/boundary trên nhiều input) hoặc **kịch bản chạy đồng thời** (2–3 request tranh chấp).
2. **Repro-First thực dụng cho bugfix:** Ưu tiên cặp log *RED trên code trước sửa $\rightarrow$ GREEN sau sửa* trên đúng bề mặt xảy ra lỗi. Nếu lỗi cần state/hạ tầng quá nặng khiến unit test đòi hỏi mock giả tạo, bỏ qua unit test và dùng script/repro gần thật nhất (*"Prefer no new test over a bad test"*).
3. **Scratch Mutation Check ("Chứng minh test biết ĐỎ"):** Với test bảo vệ bất biến cốt lõi, sau khi test PASS, tạm làm hỏng 1 điều kiện hoặc bước khóa trong code thật $\rightarrow$ xác nhận test **FAIL** $\rightarrow$ revert sạch phần làm hỏng (kiểm tra `git diff`) $\rightarrow$ xác nhận test **PASS** lại.
4. **Cấm "GREEN giả" (`sorry`):** Không hạ chuẩn assertion, skip test hoặc dùng mock che mất cơ chế khóa thật để ép xanh; nếu tầng test hiện tại chưa phủ được hạ tầng thật (VD: DB lock), ghi rõ giới hạn còn lại.
5. **Audit tĩnh tự động:** Chạy `py -B skills/testing/adk-test-authoring/scripts/test_auditor.py <test_paths>` để chặn `.skip`/`.only`, escape hatch và assertion rỗng.

## Ranh giới

- Không tăng coverage bằng test trùng lặp hoặc assertion yếu.
- Không sửa production behavior để làm test pass nếu thay đổi đó không thuộc yêu cầu.
- Không khẳng định test suite pass khi chỉ chạy một test mục tiêu.
- Không quên revert phần sửa hỏng tạm sau Scratch Mutation Check (working tree phải sạch trước khi kết thúc).
