# PocketRetro (iPhone 6s • Space Gray Handheld Console)

<p align="center">
  <img src="PocketRetro/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon.png" width="160" alt="PocketRetro App Icon" />
</p>

Ứng dụng iOS mô phỏng một chiếc máy chơi game cầm tay **vỏ nhôm Space Gray** với:
- **Màn hình LCD chấm ma trận 64×48 (4 mức sắc độ)** kèm bóng đổ kính, hiệu ứng lưu ảnh STN LCD nhẹ và viền bezel tối.
- **Đèn nền retro 4 chế độ**: `DMG` (Xanh ô-liu cổ điển), `AMB` (Hổ phách ấm), `ICE` (Xanh băng), `OFF` (Phản quang không đèn).
- **Âm thanh 8-bit chiptune** tổng hợp thật bằng `AVAudioEngine` (sóng vuông + kênh noise) kèm nút bật/tắt `SOUND` và phản hồi rung Taptic Engine cho iPhone 6s.
- **4 chế độ giải trí**:
  1. **Thú Ảo**: Chăm sóc (Ăn / Chơi / Ngủ / Tắm / Thông số), biểu cảm pixel, lưu trạng thái tự động.
  2. **Rắn Săn Mồi**: Màn chơi 30×18 ô chấm ma trận, hàng đợi phím bấm mượt, chọn Xuyên tường / Có tường, thức ăn thưởng, lưu kỷ lục.
  3. **Đồng Hồ Để Bàn**: Chữ số pixel lớn, giữ sáng màn hình, chuyển 12H/24H, chuông báo tròn giờ, đảo màu tương phản.
  4. **Đèn LED Chạy Chữ**: Hỗ trợ **tiếng Việt đầy đủ dấu**, 5 mẫu chữ sẵn + nhập chữ tùy ý, chỉnh tốc độ 1–5, đảo màu LED.

## Cấu trúc dự án

```
PocketRetro/
├── project.yml                                 # Cấu hình XcodeGen (iOS 14+, arm64, iPhone 6s)
├── .github/workflows/build-ipa.yml             # GitHub Actions build file .ipa unsigned trên macOS
├── preview/index.html                          # Bản xem trước chạy thử ngay trên trình duyệt Windows
└── PocketRetro/
    ├── Resources/
    │   ├── Info.plist
    │   ├── LaunchScreen.storyboard
    │   └── Assets.xcassets/
    └── Sources/
        ├── AppDelegate.swift
        ├── Core/
        │   ├── Models.swift                    # Chế độ, Theme LCD, Framebuffer 64x48
        │   ├── LCDMatrixView.swift             # Bộ vẽ màn hình LCD chấm ma trận + đèn nền
        │   ├── BitmapFont.swift                # Font pixel 3x5, 4x6, đồng hồ lớn, raster tiếng Việt
        │   ├── ChiptuneAudio.swift             # Bộ tổng hợp âm thanh 8-bit (AVAudioEngine)
        │   └── Haptics.swift                   # Phản hồi rung Taptic Engine
        ├── Modes/
        │   ├── MenuMode.swift
        │   ├── VirtualPetMode.swift
        │   ├── SnakeMode.swift
        │   ├── DeskClockMode.swift
        │   └── LEDMarqueeMode.swift
        └── UI/
            ├── ConsoleShellView.swift          # Vỏ nhôm Space Gray, D-pad, nút bấm, loa
            └── MainViewController.swift        # Điều phối vòng lặp 30fps & input
```

## Cách tạo file `.ipa` cho iPhone 6s từ Windows (miễn phí)

Vì việc biên dịch và đóng gói file `.ipa` iOS native cần **macOS + Xcode + iOS SDK**, máy Windows không thể trực tiếp biên dịch mã máy `arm64` cho iPhone 6s. Dự án đã đính kèm sẵn workflow **GitHub Actions** chạy trên `macos-15` để tạo file **`PocketRetro-unsigned.ipa`**:

1. Tạo 1 repository mới trên GitHub (ví dụ: `PocketRetro`).
2. Đẩy toàn bộ thư mục này lên nhánh `main`:
   ```powershell
   cd C:\Users\Lenovo\.gemini\antigravity\scratch\PocketRetro
   git init
   git add .
   git commit -m "Initial PocketRetro handheld console"
   git branch -M main
   git remote add origin https://github.com/<tai-khoan>/PocketRetro.git
   git push -u origin main
   ```
3. Mở tab **Actions** trên GitHub → workflow **Build iOS IPA (iPhone 6s)** sẽ tự chạy và xuất artifact **`PocketRetro-iPhone6s-IPA`** chứa file **`PocketRetro-unsigned.ipa`**.
4. Tải về và cài lên iPhone 6s bằng một trong các cách sau:
   - **Sideloadly** (trên Windows, dùng Apple ID miễn phí, ký lại 7 ngày/lần) — hỗ trợ mọi phiên bản iOS (bao gồm **iOS 15.8.x**).
   - **AltStore** (trên Windows + AltServer).
   - **TrollStore** (nếu iPhone 6s đang ở phiên bản iOS tương thích).

## Xem trước ngay trên Windows

Mở trực tiếp file `preview/index.html` bằng Chrome/Edge để chơi thử cả 4 chế độ, đèn nền retro và âm thanh 8-bit ngay trên máy tính.
