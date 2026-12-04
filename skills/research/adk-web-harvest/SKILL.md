---
name: adk-web-harvest
description: |
  Thu thập nội dung từ mọi URL (trang web, tài liệu, YouTube, TikTok, IG, FB, X) chạy ngầm
  thành Markdown, transcript hoặc contact sheet khung hình mà không mở browser người dùng.
  Trigger: "cào dữ liệu", "crawl web", "scrape [url]", hoặc khi user gửi link web/video/MXH.
---

# Web & Media Harvest — adk-web-harvest

## Mục tiêu
Một cửa duy nhất biến mọi URL (web thường hoặc video/MXH) thành Markdown sạch, transcript hoặc lưới khung hình contact sheet để agent đọc trực tiếp — chạy ngầm 100%, không bật cửa sổ trình duyệt làm phiền người dùng.

## Ranh Giới An Toàn (Zero-Disruption Invariants)
1. **Headless / CLI-First:** Ưu tiên CLI ngầm (`yt-dlp`, `ffmpeg`, `gallery-dl` qua `uvx` nếu cần) cho link MXH/video, và Playwright headless cho web thường.
2. **Không đụng Chrome cá nhân:** Chỉ gắn `--session` hoặc `--cdp-url` khi người dùng yêu cầu rõ.
3. **Minh bạch Login Wall:** Nếu gặp tường đăng nhập (thường gặp ở bài viết chữ Facebook / Group kín), báo rõ hoặc chuyển sang `--profile AI_Session` / `--cookies`.

## Tự động định tuyến qua `harvest.py`

Chỉ cần gọi **1 script** [`scripts/harvest.py`](scripts/harvest.py) — script tự phân loại URL:

### 1. URL Web / Blog / Docs thường (Playwright Headless)
```powershell
python "<skill-dir>/scripts/harvest.py" --url "<TARGET_URL>" --out ".agents/runtime/output.md"
```
- `--profile "$env:LOCALAPPDATA\Google\Chrome\AI_Session"`: dùng session riêng cho trang cần đăng nhập.
- `--session`: chỉ đọc tab Chrome đang mở khi người dùng yêu cầu.

### 2. URL Video & MXH (`youtube`, `tiktok`, `instagram`, `facebook`, `x`)
`harvest.py` tự động gọi [`scripts/social_fetch.py`](scripts/social_fetch.py) (không bật browser):

```powershell
# Mặc định (--social-mode text): lấy nhanh metadata, mô tả, chapters và transcript sạch (1-3s)
python "<skill-dir>/scripts/harvest.py" --url "<VIDEO_OR_SOCIAL_URL>"

# Xem hình ảnh (slide, demo, review, hook): xuất contact sheet lưới 4x4 + mô tả
python "<skill-dir>/scripts/harvest.py" --url "<VIDEO_URL>" --social-mode frames --max-sheets 4

# Tải audio gốc & tự động transcribe khi thiếu phụ đề (quét GPU CUDA ưu tiên, fallback CPU) | Tải album ảnh/carousel (IG/X)
python "<skill-dir>/scripts/harvest.py" --url "<URL>" --social-mode audio
python "<skill-dir>/scripts/harvest.py" --url "<URL>" --social-mode gallery

# Truyền cookie hoặc dùng profile riêng AI_Session nếu link FB/IG yêu cầu đăng nhập (hoặc --browser để ép dùng Playwright headless)
python "<skill-dir>/scripts/harvest.py" --url "<FB_OR_IG_URL>" --profile "$env:LOCALAPPDATA\Google\Chrome\AI_Session"
python "<skill-dir>/scripts/harvest.py" --url "<FB_OR_IG_URL>" --cookies "<cookies.txt>"
```

- Khi dùng `--profile` (hoặc khi `AI_Session` đã tồn tại và `social_fetch.py` gặp login wall `[FALLBACK_NEEDED]`), `harvest.py` tự mở profile đó ở chế độ headless để trích cookie trong memory ra file Netscape tạm cho `yt-dlp` rồi xóa ngay sau khi chạy xong (không cần cài Firefox hay xuất `cookies.txt` thủ công, và không đụng Chrome cá nhân).
- Nếu `social_fetch.py` vẫn báo `[FALLBACK_NEEDED]` (ví dụ bài chữ Facebook không có video), `harvest.py` tự chuyển sang Playwright headless.
- Chỉ dùng subagent `browser` khi cả CLI ngầm lẫn Playwright headless đều bị chặn CAPTCHA/login wall và người dùng đồng ý.
