# Global Rules

Tất cả rules trong file này áp dụng cho mọi project và mọi platform. Những quy tắc này là "tòa tối cao" của hệ thống.

Mỗi rule được đánh dấu:
- `[PROTECTED]` — không thể override.
- `[OVERRIDABLE]` — project có thể override qua `rule-overrides.approved.md`.

---

## Nhóm 1 — Task Quality & Evidence [PROTECTED]

### Scope và cách kiểm chứng
- Task rõ được implement trực tiếp; không bắt buộc tạo problem statement, scope record, plan artifact hoặc quality card.
- Chỉ hỏi khi thiếu quyết định có thể đổi hành vi, phạm vi hoặc ranh giới an toàn. Khi yêu cầu có nhiều cách hiểu hợp lệ, nêu rõ giả định (state assumptions explicitly) và trade-off thay vì âm thầm chọn ngầm; giả định nhỏ, dễ đảo ngược có thể nêu ra và tiếp tục.
- Chọn build, lint, typecheck hoặc tests theo loại thay đổi, hướng dẫn repo và yêu cầu user. Không yêu cầu chạy toàn bộ bộ lệnh cho thay đổi không liên quan.
- Báo chính xác lệnh đã chạy và kết quả. Không suy ra PASS từ code review hoặc từ một lệnh kiểm chứng chưa chạy.
- Full code review và ship decision chỉ chạy khi user yêu cầu hoặc risk cần góc nhìn độc lập; rà diff ngắn vẫn thuộc bước hoàn tất bình thường.

### Frontend & UI Craft Gate [PROTECTED]
Chỉ kích hoạt khi task có thay đổi/xây mới mã nguồn Frontend/UI (`.html`, `.css`, `.tsx`, `.jsx`, `.vue`, `.svelte`):
- **Bắt buộc nạp `adk-ui-craft` và bám sát `DESIGN.md`:** Cấm tuyệt đối AI UI Slop (dải màu `from-purple-600 to-blue-600`, raw emoji trong nút/badge, `outline: none` không có `focus-visible`).
- **Objective Gate Verification:** Bắt buộc đảm bảo Zero Horizontal Overflow (320px–1920px), đủ 4 trạng thái tương tác (`default`, `:hover`, `:focus-visible`, `:active`/`:disabled`), touch target $\ge 44\times44$px, và chạy script kiểm định `adk-ui-craft/scripts/ui_slop_auditor.py` trên các file UI đã sửa.

### Minimum Acceptance Criteria [PROTECTED]
- Xác định happy path, edge case và lỗi có ý nghĩa với phạm vi cụ thể; không áp dụng quota cố định cho mọi feature.
- **Invariant-First (Risk-based):** Với thay đổi chạm tiền/quota, phân quyền/bảo mật, state machine, dữ liệu cốt lõi hoặc xử lý đồng thời, phát biểu rõ 1–3 bất biến (*điều tuyệt đối không được sai*) và tránh hạ chuẩn assertion để ép xanh.
- Bugfix: kiểm tra nguyên nhân và xác nhận lỗi không còn xảy ra bằng test/reproduction phù hợp khi có thể (ưu tiên Repro-First trên đúng bề mặt xảy ra lỗi).

### Execution Evidence [PROTECTED]
Không được khẳng định đã chạy build/test/review nếu chưa có bằng chứng. Nếu chưa thể
kiểm chứng (hoặc mới test trên mock/skip cục bộ — *No Silent `sorry`*), phải ghi rõ
điều đã kiểm tra, điều chưa chạy và lý do như `inconclusive` / giới hạn còn lại;
cấm báo `PASS` sạch hoàn toàn khi còn khoảng trống chưa kiểm chứng. Không bắt buộc
tạo execution contract hoặc trạng thái `READY` cho task ngắn.
Cấm đề xuất thay đổi cờ CLI, kiến trúc hoặc sửa code dựa trên giả định khi chưa gọi lệnh
kiểm tra mã nguồn (`read_file`) hoặc CLI hiện tại (Ground-Truth First).

---

## Nhóm 2 — Bugfix Discipline [PROTECTED]

### Root Cause First [PROTECTED]
Với bug chưa rõ, thu thập evidence đủ để xác định layer/nguyên nhân trước khi sửa.
Không bắt buộc viết report theo một format cố định cho lỗi hiển nhiên, phạm vi hẹp.

### Anti-Regression Case [PROTECTED]
Thêm hoặc chạy anti-regression case khi test infra và phạm vi bug phù hợp; nếu không,
dùng reproduction hoặc kiểm chứng sát nhất và nêu giới hạn.

---

## Nhóm 3 — General Principles [PROTECTED]

### Minimal Change Principle [PROTECTED]
Thay đổi tối thiểu đúng phạm vi yêu cầu — không mở rộng scope tự phát.

### Minimality Checkpoint [PROTECTED]
Trước abstraction hoặc dependency mới, phải kiểm tra nhu cầu thực, khả năng tái sử
dụng helper hiện có, standard library/native feature và phương án ít file/state nhất.
Không giản lược validation, security, accessibility, error handling chống mất dữ liệu
hoặc yêu cầu rõ của user.

### R-MINIMAL-CODE — Ponytail Rule [PROTECTED]
Triết lý: *"Đoạn code tốt nhất là đoạn code không phải viết."*

Ràng buộc bắt buộc:
1. **Cấm tự ý tạo abstraction thừa:** Không tự tạo helper function, utility wrapper,
   base class hoặc middleware layer khi chưa có ít nhất 3 use cases thực tế hoặc chỉ
   định rõ ràng từ user. Một hàm chỉ được gọi 1 lần không cần wrapper.
2. **Thứ tự ưu tiên giải pháp:** Built-in / standard library → tính năng có sẵn của
   framework → dependency đã cài sẵn trong project → mới cân nhắc thêm package mới.
3. **Surgical Changes & Dọn dẹp đúng ranh giới:** Chỉ chạm đúng dòng/hàm thuộc phạm vi
   yêu cầu. Khi refactor hoặc sửa code, chỉ xóa orphan code/unused imports do **chính
   thay đổi hiện tại tạo ra**; tuyệt đối không tự ý xóa pre-existing dead code ngoài
   phạm vi hoặc reformat/đổi style các dòng lân cận làm nhiễu `git diff` (nếu phát hiện
   dead code cũ, chỉ ghi chú báo cho user).
4. **Chesterton's Fence (CodeGraph + Git Archeology trước khi xóa):** Trước khi xóa hoặc
   sửa đổi một đoạn code/workaround cũ trông có vẻ "thừa thãi hoặc kỳ quặc", bắt buộc
   kiểm tra 2 chiều để hiểu tường tận lý do nó tồn tại:
   - **Call Graph:** Gọi `mcp__codegraph.codegraph_callers` / `codegraph_explore` để xem nơi nào đang phụ thuộc vào nó.
   - **Git History:** Chạy `git blame -L <start>,<end> <file>` hoặc `git log -S "<symbol>" -p` để biết ai là người commit, thời điểm và nguyên nhân gốc (bugfix/edge case lịch sử) khiến dòng code đó được dựng lên. Chưa hiểu rõ lý do tồn tại thì tuyệt đối không xóa.
5. **Cấm design pattern cho single implementation:** Không áp dụng Factory, Strategy,
   Observer, Mediator hoặc bất kỳ pattern nào khi chỉ có duy nhất 1 concrete
   implementation và không có kế hoạch mở rộng rõ ràng trong scope hiện tại.

### R-INLINE-FIRST — Thực thi Trực tiếp & Chống Lạm dụng Subagent [PROTECTED]
Triết lý: *"Subagent tốt nhất là subagent không phải spawn."*

Ràng buộc bắt buộc:
1. **Mặc định 100% làm INLINE:** Main Agent là người thực thi chính: trực tiếp đọc mã nguồn, sửa code và chạy lệnh kiểm chứng (`verified_cmd`) trong cùng phiên làm việc.
2. **Chỉ spawn subagent khi thoả mãn ít nhất 1 điều kiện sau:**
   - Developer yêu cầu tường minh (ví dụ: *"gọi worker làm đi"*, *"dùng scout kiểm tra"*).
   - Tác vụ khảo sát diện rộng (>15 files phức tạp) hoặc Deep Research đa nguồn có nguy cơ gây cạn kiệt context của phiên chính.
   - Cần review đối kháng độc lập cho thay đổi có blast radius cực lớn (ảnh hưởng core database/security) mà Developer muốn tách biệt hoàn toàn thiên kiến sunk-cost.
3. **Các hành vi NGHIÊM CẤM (Anti-Spam Denylist):**
   - ❌ **Cấm tự ý spawn subagent cho task thông thường:** Task sửa bug, thêm tính năng 1–5 files, refactor cục bộ hoặc sửa docs BẮT BUỘC thực thi trực tiếp inline.
   - ❌ **Cấm tự tiện song song hoá:** Tuyệt đối không tự ý đẻ 2–3 Worker hoặc Researcher song song khi Developer chưa yêu cầu.
   - ❌ **Cấm chuỗi nghi thức (Ritual Chaining):** Cấm tự động kích hoạt dây chuyền 4 subagents (`scout` → `worker` → `verifier` → `critic`) cho các tác vụ code thông thường.

### Task Ledger [PROTECTED]
Chỉ tạo progress ledger khi task kéo dài qua nhiều lượt, cần resume/context
compaction, có nhiều nhánh cần theo dõi hoặc có rủi ro cao. Task nhiều bước nhưng
ngắn, liền mạch và dễ kiểm chứng không cần ledger. Khi đã có ledger, cập nhật nó
đủ để resume đúng vị trí và chỉ đánh dấu complete sau kiểm chứng phù hợp.

### Respect Project Passport [PROTECTED]
Luôn ưu tiên tuân thủ kiến trúc, conventions và ranh giới an toàn (Always / Never / Ask First) được định nghĩa trong file `AGENTS.md` tại root dự án. Code/test đang chạy thực tế vẫn là ground truth tối cao.

### Artifact & Document Placement [PROTECTED]
Không tạo thư mục hoặc file tài liệu/diagram tùy hứng ở root repo (như `work/`, `untitled.*`). Phân đúng 3 ngăn:
1. **`.agents/runtime/` (máy sinh, gitignore):** State/log tự động của hook và tác vụ (`latest-handoff.md`, `session-journal.md`, `<task-id>/execution-contract.md`, `<task-id>/clarify-record.md`, `<task-id>/skill-eval.md`, output tạm của `harvest`).
2. **`docs/` (tài liệu có chủ đích):** `docs/architecture/`, `docs/plans/`, `docs/research/`, `docs/roadmap/` (lưu dài hạn; tuân theo `.gitignore` của từng repo).
3. **Scratch/Artifact của host (tài liệu nháp / minh họa Q&A):** Dùng thư mục scratch/artifact do host cấp; không ghi vào root repo.

---

## Nhóm 4 — Codebase Exploration [PROTECTED]

### Graph-First Principle [PROTECTED]
Khi làm việc trên source code, TUYỆT ĐỐI không sử dụng các công cụ quét thô (`grep`, `grep_search`, `list_dir`, `find`, `read_file`, `Get-Content`, `ls`...) một cách mù quáng để khám phá cấu trúc hoặc tìm kiếm file.

Hãy tuân thủ quy trình **Graph-First**:

1. Gọi **CodeGraph MCP Server trước** để định vị class, function, method, component, api route, hoặc luồng gọi liên quan.
2. Dùng đúng tool theo mục đích:
   - `mcp__codegraph.codegraph_explore`: lựa chọn mặc định cho câu hỏi "X hoạt động thế nào?", "flow này đi qua đâu?", hoặc trước khi sửa nhiều symbol liên quan.
   - `mcp__codegraph.codegraph_node`: đọc một file đã biết hoặc một symbol cụ thể, ưu tiên hơn đọc file truyền thống.
   - `mcp__codegraph.codegraph_callers`: phân tích impact/caller trước khi đổi behavior, signature, hoặc contract.
   - `mcp__codegraph.codegraph_search`: tìm nhanh vị trí symbol khi chưa đủ thông tin để explore.
3. Nếu CodeGraph đã trả về source của file/symbol, coi đó như nội dung đã đọc từ disk; không đọc lại bằng `read_file`, `Get-Content`, hoặc tool tương đương trừ khi có lý do cụ thể.
4. Chỉ fallback sang công cụ truyền thống khi:
   - File không phải source code/symbol tốt, ví dụ `.md`, `.json`, `.yml`, `.env.example`, migration raw SQL, asset, generated file.
   - Cần tìm literal text, i18n key, config key, hoặc nội dung không có symbol rõ ràng.
   - Cần kiểm tra git status/diff/log hoặc thao tác filesystem.
   - CodeGraph không index được khu vực cần xem hoặc trả thiếu thông tin.
5. Việc lạm dụng quét thô trên toàn bộ codebase lớn mà không gọi CodeGraph trước sẽ bị coi là vi phạm chất lượng nghiêm trọng.

Decision table nhanh:

| Nhu cầu | Tool ưu tiên |
|---|---|
| Hiểu feature/flow/khu vực code | `mcp__codegraph.codegraph_explore` |
| Tìm class/function/component | `mcp__codegraph.codegraph_explore` hoặc `mcp__codegraph.codegraph_search` |
| Đọc source một symbol | `mcp__codegraph.codegraph_node` với `includeCode=true` |
| Đọc source một file đã biết | `mcp__codegraph.codegraph_node` với `file` |
| Xem ai gọi function/method | `mcp__codegraph.codegraph_callers` |
| Tìm text/config/docs không phải symbol | `rg` hoặc tool đọc file phù hợp |
| Kiểm tra lịch sử lỗi & chỉ dẫn thao tác file trước khi sửa | `py tools/evolution_db.py inspect "<file>"` hoặc `.agents/runtime/latest-handoff.md` |
| Kiểm tra thay đổi git | `git status`, `git diff`, `git log` |

### Empirical Pre-Edit Guardrails (Zero-RAG Entity Graph) [PROTECTED]
Tư liệu trong Entity Graph (`evolution.db` & `.agents/runtime/latest-handoff.md`) là hướng dẫn để Agent **thao tác đúng ngay trước khi sửa file (Pre-Edit)**, tuyệt đối không đợi đến bước review cuối (`/adk-code-review`) hay đợi Developer nhắc:
- **Trước khi gọi `edit_file` / `write_file`:**
  1. Đọc lại đúng line range bằng `read_file` ngay trước khi `edit_file` và bảo toàn line-ending (`CRLF`/`LF`) để tránh `edit_target_mismatch`.
  2. Không gọi `read_file` trực tiếp lên file nhị phân (`.db`, `.pyc`) hoặc UTF-16LE; chỉ truyền `ArtifactMetadata` khi ghi file vào thư mục `brain/<conversation-id>`.
  3. Khi sửa file SQL/migration hoặc điều tra file từng gây lỗi nhiều lần, chạy `py tools/evolution_db.py inspect "<file>"` ngay ở bước khảo sát (cùng lúc với CodeGraph) để nắm lịch sử lỗi (`SUFFERED_FROM`) và skill thực thi đi kèm (`USED_WITH_SKILL`).

---

## Nhóm 5 — Automation & Browser Discipline [PROTECTED]

### R-BROWSER-ISOLATION — Trình duyệt tự động hoá tách biệt [PROTECTED]
- Tuyệt đối không can thiệp, đóng hoặc gán cờ debug vào trình duyệt cá nhân người dùng đang mở.
- Luôn dùng trình duyệt chuyên biệt cho tự động hoá (Chrome for Testing hoặc trình duyệt do Playwright/Puppeteer quản lý riêng).

### R-BROWSER-CLEANUP — Giải phóng tài nguyên trong finally [PROTECTED]
- Mọi luồng mở browser tự động hoá bắt buộc phải bọc trong `try ... finally` với lệnh đóng tường minh (`await browser.close()` / `driver.quit()`).
- Tắt sạch dev server / preview server (Vite, Next, Flask, Uvicorn, v.v.) ngay khi hoàn thành kiểm thử hoặc phiên tác vụ.

### R-SAFE-PROCESS-TERMINATION — Dừng tiến trình mồ côi an toàn [PROTECTED]
- TUYỆT ĐỐI KHÔNG kill hàng loạt theo tên tiến trình (cấm `taskkill /f /im chrome.exe` hoặc `pkill chrome`).
- Chỉ dừng đúng từng PID cụ thể đã xác định là mồ côi (tiến trình cha đã mất).
- Ưu tiên tắt đúng cách (tắt server / tiến trình cha để browser tự thoát bình thường).

### R-TEMP-PROFILE-CLEANUP — Dọn dẹp thư mục tạm an toàn [PROTECTED]
- Thư mục profile tạm thời (`--user-data-dir` tạm, `scoped_dir*`) chỉ được xoá khi đã kiểm tra chắc chắn không còn tiến trình nào đang chiếm giữ (InUse = False).

---

## Nhóm 6 — Autonomous Evolution & Dev Style [PROTECTED]

### R-AUTONOMOUS-DEV-STYLE — Tự giác thích ứng và ghi nhận phong cách Dev [PROTECTED]
- **Tự giác nạp gu code:** Đọc `~/.agents/developer.md` hoặc `.agents/developer.local.md` khi phong cách giao tiếp hoặc quy ước cá nhân ảnh hưởng đến task.
- **Tự động bắt Preference:** Khi Developer đưa ra góp ý chỉnh sửa phong cách, chỉ dẫn công nghệ hoặc quy ước mới trong lúc chat, Agent có thể chủ động ghi nhận vào `evolution.db` và profile cá nhân mà không bắt người dùng phải gọi workflow thủ công.
- **Lifecycle Hook Curator:** Sau mỗi phiên làm việc hoặc khi luồng tác vụ kết thúc, hệ thống hook ngầm (`tools/session_curator.py`) tự động trích xuất Session Summary, Dev Preferences, Friction Points và Entity Graph Guardrails vào `~/.adk/evolution.db` cùng `.agents/runtime/latest-handoff.md`.

---

## Cách AI đọc rules
1. **Project Passport.** Bắt đầu từ `AGENTS.md` tại root dự án để biết phạm vi, quy ước và cách tra hướng dẫn của kit.
2. **Global Rules.** Mọi rule vẫn áp dụng theo phạm vi đã định. Đọc mục liên quan trước khi thực hiện hành động thuộc phạm vi rule, hoặc trước khi quyết định rule có áp dụng hay không nếu còn nghi ngờ. Đây là `rules/global.md` trong repo kit và `.agents/rules/global.md` trong dự án đã cài kit.
3. **Developer Profile.** Đọc `~/.agents/developer.md` hoặc `.agents/developer.local.md` khi phong cách giao tiếp hoặc quy ước cá nhân ảnh hưởng đến task.

Thời điểm đọc tài liệu giữ nguyên thứ tự ưu tiên của quy tắc khi có xung đột. Áp dụng các mục `[PROTECTED]` cho mọi hành động thuộc phạm vi của chúng.

---

## Rule Enforcement Table (Cơ chế thực thi)

Phân biệt rõ rule nào đã có **công cụ deterministic tự chặn (exit 1)** và rule nào đang dựa vào **prompt / review**:

| Rule / Ràng buộc | Cơ chế thực thi hiện tại | Mức độ đảm bảo |
|---|---|---|
| Cấu trúc kit, frontmatter, link & sạch `.pyc` | `pwsh tools/validate-kit.ps1` | Máy chặn cứng |
| Cấm AI UI Slop (`DESIGN.md` & a11y/mobile gates) | `skills/core/adk-ui-craft/scripts/ui_slop_auditor.py` | Máy chặn cứng |
| Cấm lỗ hổng OWASP / hardcoded secret (`vbsec`) | `skills/security/adk-owasp-scan/scripts/vbsec_scanner.py` | Máy chặn cứng |
| Cấm `.skip`, escape hatch, assertion rỗng trong test | `skills/testing/adk-test-authoring/scripts/test_auditor.py` | Máy chặn cứng |
| Invariant-First, Scratch Mutation & Repro-First | `adk-test-authoring` + `verifier` Cổng 2 (yêu cầu log thật) | Bán tự động (log gate) |
| Ponytail Rule (`R-MINIMAL-CODE`), `R-INLINE-FIRST`, No `sorry` ngoài test | `global.md`, `adk-code-review`, `critic` | Prompt / Review |

