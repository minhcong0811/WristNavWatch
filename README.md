# WristNav Watch — Chỉ đường rẽ từng bước cho Apple Watch SE

Dự án mã nguồn native (**SwiftUI · iOS 17+ · watchOS 10+**) lấy cảm hứng từ **WristNav (trước đây là BandNav)** tại `https://minhngoc2512.github.io/bandnav/`, được thiết kế tối ưu cho **Apple Watch SE (Gen 1, Gen 2 và Gen 3 — cả bản 40mm & 44mm)**.

> **Lưu ý về tương thích:**
> - **Apple Watch SE (thế hệ 1, 2020):** hỗ trợ tối đa watchOS 10 → **Tương thích đầy đủ** (`watchOS 10.0+`).
> - **Apple Watch SE (thế hệ 2, 2022) & SE (thế hệ 3, 2025):** hoàn toàn tương thích.
> - Không dùng thư viện bên thứ 3 (CocoaPods/SPM), chỉ dùng API native của Apple (`SwiftUI`, `MapKit`, `CoreLocation`, `WatchConnectivity`, `WatchKit`, `HealthKit`).

---

## So sánh với WristNav (Android / Xiaomi Smart Band 10)

| Tính năng | WristNav (BandNav) gốc | WristNav Watch (Apple Watch SE) |
| :--- | :--- | :--- |
| Đọc chỉ đường Google Maps | Đọc thông báo nền (`NotificationListener`) | iOS không cho app thứ 3 đọc thông báo Google Maps nền → dùng **bản đồ tích hợp** + **dán link/toạ độ Google Maps** + nút mở nhanh Google Maps |
| Định tuyến xe máy (tránh cao tốc) | Valhalla FOSSGIS (`motorcycle`) | **Valhalla FOSSGIS** (`motorcycle`, `use_highways: 0`, `use_tolls: 0`) + dự phòng `MKDirections` |
| Tìm kiếm địa điểm | Photon (Komoot) làm tròn toạ độ ~1 km | **Photon (Komoot)** làm tròn 2 số thập phân (~1 km) + dự phòng `MKLocalSearch` |
| Màn hình dẫn đường trên cổ tay | Màn hình cố định nền đen AMOLED | Màn hình **OLED đen tuyền `#000000`**, tự mở khi bắt đầu dẫn đường, tự tắt khi dừng |
| 3 chế độ hiển thị | Mũi tên / Thông minh (~300m) / Bản đồ | **Mũi tên** / **Thông minh** (tự mở bản đồ khi còn ≤300m) / **Bản đồ** liên tục |
| Cảnh báo rung trước chỗ rẽ | 1, 2, 3 nhịp ở 200, 100, 50m | `WKInterfaceDevice` rung 1/2/3 nhịp ở **200m / 100m / 50m** (chỉnh được, nhịp ngắn/dài) |
| Tuỳ biến hiển thị & xem trước | Cỡ mũi tên/chữ, 5 màu nhấn, ẩn/hiện dòng | **Live Preview Apple Watch SE 44mm** ngay trên iPhone, 5 màu nhấn, preset Nhỏ/Vừa/Lớn + slider chi tiết |
| Chạy mô phỏng | Có nút chạy mô phỏng | Có sẵn **Chạy thử tuyến mẫu Hà Nội** (offline, chạy được cả trên iPhone lẫn **độc lập trên Watch**) |
| Chế độ trực tiếp (Live Mode) | Pin, bước chân, kcal, nhịp tim (tuỳ chọn) | Tốc độ GPS, pin Watch/iPhone, nhịp tim/bước chân/kcal qua **HealthKit** (mặc định tắt để tiết kiệm pin) |

---

## Cấu trúc thư mục

```text
WristNavWatch/
├── project.yml                         # File cấu hình XcodeGen
├── WristNav.xcodeproj/                 # Project Xcode (kèm 2 schemes: WristNav, WristNavWatch)
├── Shared/                             # Code dùng chung iOS & watchOS
│   ├── Models/                         # ManeuverType, NavigationModels, SettingsModels, WatchConnectivityCodec
│   ├── Services/                       # Polyline6Decoder, GeoMath, GoogleMapsLinkParser, Localization, PlaceSearchService, RoutingService
│   └── UI/                             # ManeuverArrowView (bao gồm hiển thị lối ra vòng xuyến)
├── WristNavIOS/                        # App đồng hành trên iPhone (iOS 17+)
│   ├── State/                          # LocationManager, PhoneConnectivityManager, NavigationEngine, AppState
│   └── Views/                          # HomeView, RoutePickerView, ActiveNavigationView, WatchPreviewCard, ScreenCustomizeView, DeviceView
├── WristNavWatchApp/                   # App chạy trên Apple Watch SE (watchOS 10+)
│   ├── State/                          # HapticManager, ExtendedSessionManager, WatchLocationTracker, HealthMetricsManager, WatchConnectivityReceiver, WatchAppState
│   └── Views/                          # WatchRootView, TurnByTurnView, WatchMiniMapView, WatchLiveMetricsView, WatchIdleView, WatchQuickSettingsView
├── WristNavTests/                      # Unit tests (XCTest)
└── .github/workflows/build-watchos.yml # CI tự động build & test trên macOS (GitHub Actions)
```

---

## Cài trực tiếp bằng máy Windows (không cần Mac, Apple ID miễn phí)

Bạn có thể cài **cả app iPhone lẫn Apple Watch SE** ngay từ Windows bằng **GitHub Actions** (build miễn phí file `.ipa` chứa sẵn `Watch/WristNavWatch.app`) kết hợp **WatchBridge** (công cụ mã nguồn mở hỗ trợ ký lại & cài app companion `watchOS` không cần Xcode):

1. **Lấy file `WristNav-unsigned.ipa` (tự động build trên GitHub):**
   - Đẩy thư mục `WristNavWatch` lên một repo GitHub của bạn.
   - Mở tab **Actions** → chọn workflow **Build & Test WristNav Watch** (hoặc bấm **Run workflow**).
   - Sau khi chạy xong job `build-device-ipa`, tải artifact **`WristNav-unsigned-ipa`** và giải nén để lấy file **`WristNav-unsigned.ipa`** (đã đóng gói sẵn `WristNav.app/Watch/WristNavWatch.app`).
2. **Chuẩn bị máy Windows:**
   - Cài ứng dụng **Apple Devices** (hoặc **iTunes**) từ Microsoft Store để Windows có driver Apple Mobile Device USB.
   - Tải **WatchBridge** tại: https://github.com/AdminZachary/WatchBridge *(trước đây là `iloader-for-windows`; yêu cầu Windows 10 22H2+ / Windows 11)*.
3. **Cài lên iPhone & Apple Watch SE:**
   - Cắm cáp USB nối iPhone (đã ghép đôi với Apple Watch SE) vào máy Windows và chọn **Tin cậy (Trust)**.
   - Mở **WatchBridge**, đăng nhập bằng **Apple ID miễn phí** (thường nên dùng Apple ID phụ nếu cẩn thận).
   - Làm theo hướng dẫn trong WatchBridge để bật **Developer Mode** trên cả **iPhone** và **Apple Watch SE**.
   - Kéo thả file **`WristNav-unsigned.ipa`** vào WatchBridge → công cụ sẽ tự viết lại Bundle ID đồng bộ cho cả iOS & watchOS, ký bằng Apple ID miễn phí, cài lên iPhone rồi đẩy `WristNavWatch` sang Apple Watch SE.
   - Với Apple ID miễn phí, chứng chỉ có hạn **7 ngày** (WatchBridge hỗ trợ tự gia hạn lại qua Wi-Fi).

> **Lưu ý về HealthKit (Nhịp tim / Bước chân / Calo):**
> `WristNavWatchApp/WristNavWatch.entitlements` đã được để trống mặc định (`<dict/>`) để tương thích **Apple ID miễn phí** (Apple từ chối entitlement HealthKit trên tài khoản free). Toàn bộ tính năng dẫn đường, bản đồ, tốc độ GPS, pin và rung đều hoạt động đầy đủ; riêng dữ liệu HealthKit trong *Chế độ trực tiếp* sẽ tự bỏ qua nhẹ nhàng. Nếu bạn có tài khoản **Apple Developer trả phí ($99/năm)**, có thể bật lại capability **HealthKit** trong Xcode trước khi build.

---

## Cách build và cài bằng máy Mac + Xcode

Nếu sau này có máy Mac với Xcode 15+, bạn có 2 cách:

### Cách 1: Cài trực tiếp lên iPhone & Apple Watch SE bằng Xcode (miễn phí với Apple ID thường)
1. Copy thư mục `WristNavWatch` sang máy Mac (cài sẵn Xcode 15 hoặc mới hơn).
2. Mở file `WristNav.xcodeproj` (hoặc chạy `xcodegen generate` nếu bạn đã cài XcodeGen).
3. Trong **Signing & Capabilities**, chọn **Team** là Apple ID của bạn cho **cả 2 target**:
   - `WristNav` (iPhone) → đổi Bundle Identifier nếu bị trùng (ví dụ `com.<tenban>.wristnav`).
   - `WristNavWatch` (Apple Watch) → đổi theo dạng `com.<tenban>.wristnav.watchkitapp` và cập nhật lại key `WKCompanionAppBundleIdentifier` trong `WristNavWatchApp/Info.plist`.
4. Cắm iPhone (đã ghép đôi với Apple Watch SE), bật **Developer Mode** trên cả iPhone lẫn Apple Watch SE (`Settings → Privacy & Security → Developer Mode`).
5. Chọn scheme **`WristNav`**, chọn iPhone của bạn và nhấn **Run (⌘R)**. App trên Apple Watch SE sẽ tự động được cài kèm!
   - Hoặc chọn scheme **`WristNavWatch`** để chạy thử trực tiếp trên **Apple Watch SE Simulator** (kể cả không có GPS vẫn có nút **Chạy thử mẫu** ngay trên đồng hồ).

### Cách 2: Kiểm tra build tự động bằng GitHub Actions (không cần máy Mac)
1. Đẩy thư mục `WristNavWatch` lên một repository GitHub.
2. GitHub Actions (`.github/workflows/build-watchos.yml`) sẽ tự chạy trên `macos-15`, cài XcodeGen, build cả `WristNav` (iOS Simulator) + `WristNavWatch` (watchOS Simulator) và chạy toàn bộ `WristNavTests`.

---

## Thử nhanh không cần ra đường
- Trên **iPhone**: nhấn **"Chạy thử tuyến mẫu Hà Nội"** ở màn hình chính → app sẽ mô phỏng hành trình Hồ Hoàn Kiếm → Phố Tràng Thi → Nguyễn Thái Học → Kim Mã → Nguyễn Chí Thanh → Đường Láng, tự đồng bộ mũi tên, khoảng cách đếm ngược, tự bật bản đồ nhỏ khi còn ≤300m và rung trên Apple Watch SE.
- Trên **Apple Watch SE**: mở WristNav Watch → nhấn **"Chạy thử mẫu"** để xem ngay hoạt động độc lập mà không cần mở iPhone.
- Bạn cũng có thể dán trực tiếp link hoặc toạ độ Google Maps (ví dụ `21.0285, 105.8542` hoặc link `https://www.google.com/maps/@...`) vào ô tìm kiếm.
