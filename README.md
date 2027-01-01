# HoangAnhCALL — Chặn số điện thoại rác / scam (iOS)

App iOS chặn cuộc gọi theo danh sách đầu số do bạn tự cấu hình.
Gồm 2 phần: app chính (SwiftUI) + Call Directory Extension (CallKit).

## 0. Lấy file .ipa mà không cần máy Mac (GitHub Actions)

Trong project đã có sẵn workflow `.github/workflows/build-ipa.yml`. Chỉ cần đưa project lên GitHub
là GitHub tự dùng máy macOS miễn phí để biên dịch và trả về file `.ipa` (chưa ký):

1. Tạo một repo mới trên GitHub (Private cũng được).
2. Upload **toàn bộ nội dung** thư mục này lên repo — nhớ giữ cả thư mục `.github/workflows/`.
   (Cách nhanh: `git init && git add -A && git commit -m init && git push`.)
3. Vào tab **Actions** → job **Build HoangAnhCALL IPA (unsigned)** tự chạy (hoặc bấm *Run workflow*).
   Chờ khoảng 3–5 phút.
4. Bấm vào lần chạy → mục **Artifacts** → tải **HoangAnhCALL-unsigned-ipa** → giải nén ra
   `HoangAnhCALL-unsigned.ipa`.

### Ký và cài lên iPhone

File `.ipa` sinh ra chưa được ký nên chưa cài trực tiếp được. Ký bằng Apple ID của bạn:

- **Windows/Mac**: cài **Sideloadly** (sideloadly.io) → kéo file `.ipa` vào → nhập Apple ID → Start.
  Hoặc **AltStore / SideStore**.
- Trên iPhone sau khi cài: *Cài đặt > Cài đặt chung > VPN & Quản lý thiết bị* → tin cậy chứng chỉ.
- Apple ID miễn phí: app hết hạn sau 7 ngày, cài lại là chạy tiếp.

> ⚠️ Lưu ý thật: app dùng **App Group** để app chính và Extension đọc chung danh sách số.
> Apple ID **miễn phí (Personal Team) không bật được App Group** — Xcode/Sideloadly sẽ báo lỗi
> hoặc Extension không đọc được danh sách. Muốn chạy đủ tính năng cần **Apple Developer Program
> ($99/năm)**, hoặc build thẳng từ Xcode trên Mac bằng tài khoản đã mua.

## 1. Vì sao không có sẵn file .ipa

iOS bắt buộc mọi app phải được **biên dịch và ký** bằng Xcode trên macOS với tài khoản Apple.
Không thể tạo file .ipa dùng được trên máy Linux. Vì vậy đây là **toàn bộ project Xcode** —
bạn mở trên Mac, ký bằng Apple ID của bạn (miễn phí cũng được), rồi cài thẳng lên iPhone.

## 2. Yêu cầu

- Một máy Mac có Xcode 14 trở lên (hoặc dùng Mac thuê theo giờ / GitHub Actions runner macOS).
- iPhone chạy iOS 15 trở lên. **Phải chạy trên máy thật** — Call Directory Extension không hoạt động trên Simulator.
- Apple ID (tài khoản miễn phí cũng build được, nhưng app hết hạn sau 7 ngày phải cài lại).

## 3. Các bước build

1. Giải nén, mở file `HoangAnhCALL.xcodeproj` bằng Xcode.
2. Chọn target **HoangAnhCALL** → tab *Signing & Capabilities*:
   - Tick *Automatically manage signing*.
   - Chọn *Team* = Apple ID của bạn.
   - Nếu Xcode báo trùng Bundle Identifier, đổi `com.hoanganhcall.app` thành thứ gì đó riêng của bạn,
     **và đổi luôn** cho target CallBlocker (`...CallBlocker`) + App Group (`group.com.hoanganhcall.app`).
3. Làm tương tự cho target **CallBlocker** (cùng Team, cùng App Group).
4. Cắm iPhone, chọn thiết bị ở thanh trên cùng, bấm **Run (▶)**.
   - Lần đầu trên máy: *Cài đặt > Cài đặt chung > VPN & Quản lý thiết bị* → tin cậy chứng chỉ nhà phát triển.
5. Trên iPhone: *Cài đặt > Điện thoại > Gọi bị chặn & nhận diện cuộc gọi* → bật **HoangAnhCALL**.
6. Mở app, thêm đầu số, bấm **Tải lại danh sách chặn**.

> Nếu file `.xcodeproj` không mở được: cài XcodeGen (`brew install xcodegen`) rồi chạy `xcodegen generate`
> trong thư mục này — file `project.yml` đã có sẵn cấu hình tương đương.

## 4. Cách dùng

- Nhập đầu số (ví dụ `0281234`), chọn độ dài số đầy đủ (10 cho di động, 11 cho số cố định 02x).
- App sinh ra toàn bộ số điện thoại bắt đầu bằng đầu số đó và nạp cho iOS chặn.
- Bật/tắt từng đầu số bằng công tắc, vuốt để xoá.

## 5. Giới hạn quan trọng của iOS (đọc kỹ)

CallKit **không hỗ trợ chặn theo đầu số**, chỉ chặn theo **số đầy đủ**.
Nên khi bạn nhập `028`, app phải sinh toàn bộ 100.000.000 số bắt đầu bằng 028 — không khả thi
(iOS sẽ từ chối / treo khi nạp).

Vì vậy app đặt giới hạn:
- Tối đa **1.000.000 số** cho mỗi đầu số.
- Tối đa **2.000.000 số** cho toàn bộ danh sách.

Muốn chặn cả loạt số 028, bạn nhập đầu số dài hơn, ví dụ:
- `0281234` (7 chữ số) + đầy đủ 11 chữ số → 10.000 số.
- `028123` (6 chữ số) → 100.000 số.
- `0912` (4 chữ số) + đầy đủ 10 chữ số → 1.000.000 số (mức tối đa).

Số càng ngắn thì danh sách càng lớn, nạp càng lâu và tốn pin hơn.

## 6. Cấu trúc thư mục

```
HoangAnhCALL/
├── HoangAnhCALL.xcodeproj/     # project Xcode
├── project.yml                 # cấu hình XcodeGen dự phòng
├── HoangAnhCALL/               # app chính
│   ├── HoangAnhCALLApp.swift
│   ├── ContentView.swift
│   ├── PrefixEngine.swift      # sinh danh sách số từ đầu số (dùng chung)
│   ├── SharedStore.swift       # lưu qua App Group (dùng chung)
│   ├── Info.plist
│   └── HoangAnhCALL.entitlements
└── CallBlocker/                # Call Directory Extension
    ├── CallDirectoryHandler.swift
    ├── Info.plist
    └── CallBlocker.entitlements
```
