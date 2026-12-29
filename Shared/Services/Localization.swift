import Foundation

/// Lightweight bilingual (VI / EN) string catalog synchronized with WristNav's terminology.
enum L10n {
    static func t(_ key: String, lang: AppLanguage) -> String {
        switch lang {
        case .vi: return vi[key] ?? en[key] ?? key
        case .en: return en[key] ?? vi[key] ?? key
        }
    }

    static func transportName(_ mode: TransportMode, lang: AppLanguage) -> String {
        switch mode {
        case .motorbike: return t("mode_motorbike", lang: lang)
        case .car: return t("mode_car", lang: lang)
        case .walk: return t("mode_walk", lang: lang)
        }
    }

    static func displayModeName(_ mode: WatchDisplayMode, lang: AppLanguage) -> String {
        switch mode {
        case .arrows: return t("watch_mode_arrows", lang: lang)
        case .smart: return t("watch_mode_smart", lang: lang)
        case .map: return t("watch_mode_map", lang: lang)
        }
    }

    static func displayModeSubtitle(_ mode: WatchDisplayMode, lang: AppLanguage) -> String {
        switch mode {
        case .arrows: return t("watch_mode_arrows_sub", lang: lang)
        case .smart: return t("watch_mode_smart_sub", lang: lang)
        case .map: return t("watch_mode_map_sub", lang: lang)
        }
    }

    static func greeting(hour: Int, lang: AppLanguage) -> String {
        if hour < 12 { return t("greet_morning", lang: lang) }
        if hour < 18 { return t("greet_afternoon", lang: lang) }
        return t("greet_evening", lang: lang)
    }

    private static let vi: [String: String] = [
        "tab_nav": "Chỉ đường",
        "tab_screen": "Màn hình",
        "tab_device": "Thiết bị",
        "greet_morning": "Chào buổi sáng",
        "greet_afternoon": "Chào buổi chiều",
        "greet_evening": "Chào buổi tối",
        "hero_title": "Bạn muốn đi đâu?",
        "hero_subtitle": "Dùng bản đồ tích hợp · đồng bộ Apple Watch SE",
        "search_placeholder": "Tìm địa điểm hoặc dán link Google Maps",
        "demo_button": "Chạy thử tuyến mẫu Hà Nội",
        "demo_subtitle": "Mô phỏng rẽ từng bước & rung trên Apple Watch SE",
        "recent_places": "Nơi gần đây",
        "no_recent": "Chưa có địa điểm gần đây",
        "clear": "Xoá",
        "use_google_maps": "Mở Google Maps",
        "watch_display_title": "Hiển thị trên Apple Watch",
        "watch_mode_arrows": "Mũi tên",
        "watch_mode_smart": "Thông minh",
        "watch_mode_map": "Bản đồ",
        "watch_mode_arrows_sub": "Chỉ mũi tên lớn, tiết kiệm pin",
        "watch_mode_smart_sub": "Tự mở bản đồ khi cách chỗ rẽ 300m",
        "watch_mode_map_sub": "Luôn hiện bản đồ và dải chỉ dẫn",
        "mode_motorbike": "Xe máy",
        "mode_car": "Ô tô",
        "mode_walk": "Đi bộ",
        "start_nav": "Bắt đầu",
        "start_sim": "Chạy mô phỏng",
        "stop_nav": "Dừng",
        "stop_nav_full": "Dừng dẫn đường",
        "route_options": "Chọn cung đường",
        "routing_loading": "Đang tìm cung đường...",
        "routing_error": "Không tìm được đường đi",
        "sim_badge": "MÔ PHỎNG",
        "arrived_title": "Đã tới nơi!",
        "next_turn_prefix": "Sau đó",
        "rerouting": "Đang tính lại đường...",
        "watch_connected": "Đã kết nối Watch",
        "watch_paired_bg": "Đã ghép đôi (nền)",
        "watch_not_installed": "Chưa cài app Watch",
        "watch_disconnected": "Chưa kết nối Watch",
        "watch_standalone": "Chế độ độc lập",
        "screen_subtab_style": "Chữ và màu",
        "screen_subtab_haptic": "Rung khi rẽ",
        "accent_color": "Màu nhấn",
        "arrow_size": "Cỡ mũi tên",
        "distance_size": "Cỡ khoảng cách",
        "street_size": "Cỡ tên đường",
        "size_small": "Nhỏ",
        "size_medium": "Vừa",
        "size_large": "Lớn",
        "show_street": "Hiện tên đường",
        "show_remaining": "Hiện thời gian & quãng đường",
        "show_eta": "Hiện giờ đến dự kiến",
        "show_next_turn": "Hiện hướng rẽ tiếp theo",
        "show_aura": "Hiệu ứng sáng viền dưới",
        "keep_awake": "Giữ sáng khi dẫn đường",
        "smart_trigger": "Ngưỡng tự mở bản đồ",
        "haptic_enable": "Rung trước chỗ rẽ",
        "haptic_long": "Nhịp dài (~0,5 giây)",
        "haptic_test": "Thử rung trên Watch",
        "threshold_row": "Rung %d nhịp khi còn %d m",
        "device_title": "Apple Watch SE",
        "device_subtitle_format": "watchOS 10+ · 40mm / 44mm",
        "action_test_screen": "Gửi thử",
        "action_test_haptic": "Thử rung",
        "action_close_watch": "Đóng app",
        "section_general": "Cài đặt chung",
        "default_transport": "Phương tiện mặc định",
        "live_mode": "Chế độ trực tiếp (Pin, Tốc độ, Nhịp tim)",
        "live_mode_note": "Mặc định tắt để tiết kiệm pin. Đọc nhịp tim/bước chân qua HealthKit.",
        "language": "Ngôn ngữ",
        "unit": "Đơn vị khoảng cách",
        "section_permissions": "Quyền truy cập",
        "perm_location": "Vị trí GPS",
        "perm_granted": "Đã cấp",
        "perm_needed": "Chưa cấp",
        "section_about": "Nguồn dữ liệu & Thông tin",
        "about_text": "Lấy cảm hứng từ WristNav (BandNav) của Minh Ngoc. Dữ liệu bản đồ: OpenStreetMap · Định tuyến: Valhalla FOSSGIS (tránh cao tốc cho xe máy) · Tìm kiếm: Photon (Komoot).",
        "watch_idle_title": "Sẵn sàng chỉ đường",
        "watch_idle_hint": "Chọn điểm đến trên iPhone hoặc chạy thử tuyến mẫu ngay trên đồng hồ.",
        "watch_start_demo": "Chạy thử mẫu",
        "watch_settings": "Tuỳ chỉnh",
        "watch_metrics_title": "Trực tiếp",
        "watch_speed": "Tốc độ",
        "watch_battery": "Pin Watch",
        "phone_battery": "Pin iPhone",
        "watch_hr": "Nhịp tim",
        "watch_steps": "Bước chân",
        "watch_kcal": "Năng lượng",
        "watch_display_label": "Chế độ màn hình",
        "coords_parsed": "Toạ độ từ Google Maps",
        "searching": "Đang tìm kiếm...",
        "no_results": "Không tìm thấy kết quả phù hợp",
        "exit_roundabout": "Lối ra %d",
        "step_counter": "Bước %d/%d",
        "gmaps_fallback_note": "Trên iOS không đọc được thông báo Google Maps nền — hãy tìm trực tiếp hoặc dán link Google Maps vào ô tìm kiếm.",
        "watch_pulse_count": "Rung"
    ]

    private static let en: [String: String] = [
        "tab_nav": "Navigate",
        "tab_screen": "Screen",
        "tab_device": "Device",
        "greet_morning": "Good morning",
        "greet_afternoon": "Good afternoon",
        "greet_evening": "Good evening",
        "hero_title": "Where to?",
        "hero_subtitle": "Built-in map · synced to Apple Watch SE",
        "search_placeholder": "Search place or paste Google Maps link",
        "demo_button": "Run Hanoi Demo Route",
        "demo_subtitle": "Simulate turn-by-turn & haptics on Apple Watch SE",
        "recent_places": "Recent places",
        "no_recent": "No recent places yet",
        "clear": "Clear",
        "use_google_maps": "Open Google Maps",
        "watch_display_title": "Apple Watch display",
        "watch_mode_arrows": "Arrows",
        "watch_mode_smart": "Smart",
        "watch_mode_map": "Map",
        "watch_mode_arrows_sub": "Large crisp arrow, saves battery",
        "watch_mode_smart_sub": "Auto-opens mini-map within 300m of turn",
        "watch_mode_map_sub": "Always show map with turn banner",
        "mode_motorbike": "Motorbike",
        "mode_car": "Car",
        "mode_walk": "Walk",
        "start_nav": "Start",
        "start_sim": "Simulate",
        "stop_nav": "Stop",
        "stop_nav_full": "Stop navigation",
        "route_options": "Choose route",
        "routing_loading": "Finding routes...",
        "routing_error": "Could not calculate route",
        "sim_badge": "SIM",
        "arrived_title": "You arrived!",
        "next_turn_prefix": "Then",
        "rerouting": "Rerouting...",
        "watch_connected": "Watch connected",
        "watch_paired_bg": "Paired (background)",
        "watch_not_installed": "Watch app missing",
        "watch_disconnected": "Watch disconnected",
        "watch_standalone": "Standalone",
        "screen_subtab_style": "Text & Color",
        "screen_subtab_haptic": "Turn Haptics",
        "accent_color": "Accent color",
        "arrow_size": "Arrow size",
        "distance_size": "Distance size",
        "street_size": "Street name size",
        "size_small": "Small",
        "size_medium": "Medium",
        "size_large": "Large",
        "show_street": "Show street name",
        "show_remaining": "Show time & distance left",
        "show_eta": "Show ETA",
        "show_next_turn": "Show next turn hint",
        "show_aura": "Bottom aura glow",
        "keep_awake": "Keep screen awake",
        "smart_trigger": "Smart map trigger distance",
        "haptic_enable": "Vibrate before turns",
        "haptic_long": "Long pulse (~0.5s)",
        "haptic_test": "Test Watch haptic",
        "threshold_row": "%d pulse(s) at %d m",
        "device_title": "Apple Watch SE",
        "device_subtitle_format": "watchOS 10+ · 40mm / 44mm",
        "action_test_screen": "Preview",
        "action_test_haptic": "Test buzz",
        "action_close_watch": "Close",
        "section_general": "General",
        "default_transport": "Default vehicle",
        "live_mode": "Live figures (Battery, Speed, HR)",
        "live_mode_note": "Off by default to save battery. Reads HR & steps via HealthKit.",
        "language": "Language",
        "unit": "Distance unit",
        "section_permissions": "Permissions",
        "perm_location": "GPS Location",
        "perm_granted": "Granted",
        "perm_needed": "Needed",
        "section_about": "Data Sources & About",
        "about_text": "Inspired by WristNav (BandNav) by Minh Ngoc. Map data: OpenStreetMap · Routing: Valhalla FOSSGIS (motorbike avoids motorways) · Search: Photon (Komoot).",
        "watch_idle_title": "Ready to guide",
        "watch_idle_hint": "Pick a destination on iPhone or start the built-in demo route right on your watch.",
        "watch_start_demo": "Run demo",
        "watch_settings": "Settings",
        "watch_metrics_title": "Live",
        "watch_speed": "Speed",
        "watch_battery": "Watch",
        "phone_battery": "iPhone",
        "watch_hr": "Heart rate",
        "watch_steps": "Steps",
        "watch_kcal": "Active kcal",
        "watch_display_label": "Display mode",
        "coords_parsed": "Coordinates from Google Maps",
        "searching": "Searching...",
        "no_results": "No matching places found",
        "exit_roundabout": "Exit %d",
        "step_counter": "Step %d/%d",
        "gmaps_fallback_note": "iOS does not allow reading Google Maps notifications — search here or paste a Google Maps link.",
        "watch_pulse_count": "Pulse"
    ]
}
