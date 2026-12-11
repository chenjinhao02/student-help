import Foundation

// MARK: - 通用工具

func docsURL(_ name: String) -> URL {
    FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        .appendingPathComponent(name)
}

func weekdayName(_ day: Int) -> String {
    let names = ["周一","周二","周三","周四","周五","周六","周日"]
    return names[(max(1, min(7, day))) - 1]
}

func fmtDur(_ t: TimeInterval) -> String {
    let s = Int(t.rounded())
    return String(format: "%02d:%02d", s / 60, s % 60)
}

extension Date {
    var dayString: String {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: self)
    }
    /// 1 = 周一 ... 7 = 周日
    var weekdayIndex: Int {
        let w = Calendar.current.component(.weekday, from: self)
        return w == 1 ? 7 : w - 1
    }
}

extension String {
    var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }
}