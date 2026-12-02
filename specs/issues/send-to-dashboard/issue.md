# Dashboard / tool theo dõi giao tiếp giữa các session Claude Code

**Status:** Ý tưởng, chưa bắt đầu. Chưa có GitHub issue (khi tạo thì đổi tên thư mục thành `<n>-send-to-dashboard`).

## Yêu cầu gốc
- "có nên thêm ui/ux cho việc theo dõi giao tiếp giữa 2 session ko"
- "sau này cần làm 1 trang dashboard hay tool riêng ko"

## Hiện trạng (đã có trong skill `send-to`, PR #53)
- Mỗi tin có mã `MMDD-HHMM`; tin trả lời dùng lại mã của yêu cầu.
- Mọi tin gửi và trả lời ghi một dòng vào `~/.send-to/log.md` (chỉ ghi nối, dùng chung mọi session và tài khoản Claude trên máy).
- `/send-to status` liệt kê yêu cầu chưa có trả lời, gợi ý gửi lại khi session đích đã đóng.

## Khi nào mới làm
Chỉ làm khi có một trong các dấu hiệu:
- Hơn khoảng 10 yêu cầu còn chờ mỗi ngày.
- Từ 3 dự án trở lên nhắn qua lại với nhau.
- Cần xem lại lịch sử trao đổi theo dự án.

## Hướng đã bàn
- **Ưu tiên:** bảng nhỏ cạnh khung chat Claude Code, làm bằng skill `plugin-authoring`, đọc thẳng `~/.send-to/log.md`. Không phải đăng lại khi log đổi.
- **Không chọn:** trang dashboard trên web (Artifact) — giả định: không đọc được file trên máy, mỗi lần cập nhật phải đăng lại. Chưa kiểm chứng kỹ khả năng đọc dữ liệu của Artifact.
- **Không chọn:** viết tool riêng — không đáng công với lượng tin hiện tại.

## Câu hỏi để ngỏ
- Bảng hiện gì: chỉ yêu cầu còn chờ, hay cả lịch sử theo dự án?
- Có cần nhắc khi yêu cầu chờ quá lâu không, và bao lâu là quá lâu?
- Tin trả lời bằng tay (không qua `send-to`) không có dòng trong log, nên bị tính là còn chờ: chấp nhận, hay bảng cho đánh dấu tay là đã xong?
