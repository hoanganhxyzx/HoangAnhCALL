import Foundation

/// Bộ máy sinh danh sách số điện thoại cần chặn từ đầu số.
/// Dùng chung cho cả app và Call Directory Extension.
enum PrefixEngine {

    /// Mã quốc gia dùng để đổi số nội địa sang dạng E.164 (không có dấu +).
    static let countryCode = "84"

    /// Giới hạn an toàn: mỗi đầu số sinh tối đa bao nhiêu số.
    static let maxNumbersPerRule = 1_000_000
    /// Giới hạn an toàn: tổng danh sách chặn tối đa bao nhiêu số.
    static let maxTotalNumbers = 2_000_000

    struct Rule: Codable, Identifiable, Hashable {
        var id: UUID = UUID()
        /// Đầu số người dùng nhập, ví dụ "028" hoặc "0281234".
        var prefix: String
        /// Độ dài số đầy đủ theo cách bấm máy (10 với di động, 11 với số cố định 02x).
        var totalDigits: Int
        var enabled: Bool = true
    }

    enum RuleError: LocalizedError {
        case empty
        case tooShort
        case tooMany(Int)
        case totalTooMany(Int)

        var errorDescription: String? {
            switch self {
            case .empty:
                return "Bạn chưa nhập đầu số."
            case .tooShort:
                return "Đầu số quá ngắn, hãy nhập ít nhất 3 chữ số."
            case .tooMany(let n):
                let limit = PrefixEngine.maxNumbersPerRule
                return "Đầu số này sinh ra \(n) số, vượt giới hạn \(limit) số cho mỗi đầu số. Hãy nhập thêm 1–2 chữ số cho cụ thể hơn."
            case .totalTooMany(let n):
                let limit = PrefixEngine.maxTotalNumbers
                return "Tổng danh sách sẽ là \(n) số, vượt giới hạn \(limit) số. Hãy bớt đầu số hoặc nhập cụ thể hơn."
            }
        }
    }

    // MARK: - Chuẩn hoá

    /// Chỉ giữ lại chữ số.
    static func digits(_ raw: String) -> String {
        return raw.filter { $0.isNumber }
    }

    /// "028" -> "8428" (dạng E.164, không có dấu +).
    static func e164Prefix(_ prefix: String) -> String {
        var p = digits(prefix)
        if p.hasPrefix("0") {
            p.removeFirst()
            p = countryCode + p
        } else if !p.hasPrefix(countryCode) {
            p = countryCode + p
        }
        return p
    }

    /// Số chữ số còn phải sinh thêm sau đầu số.
    static func remainingDigits(for rule: Rule) -> Int {
        let p = digits(rule.prefix)
        return max(0, rule.totalDigits - p.count)
    }

    static func pow10(_ n: Int) -> Int {
        var v = 1
        for _ in 0..<max(0, n) { v *= 10 }
        return v
    }

    /// Số lượng số mà một đầu số sẽ sinh ra.
    static func count(for rule: Rule) -> Int {
        let r = remainingDigits(for: rule)
        if r <= 0 { return 1 }
        if r > 9 { return Int.max }
        return pow10(r)
    }

    /// Kiểm tra hợp lệ trước khi thêm vào danh sách.
    static func validate(prefix rawPrefix: String, totalDigits: Int, existing: [Rule]) throws -> Rule {
        let p = digits(rawPrefix)
        guard !p.isEmpty else { throw RuleError.empty }
        guard p.count >= 3 else { throw RuleError.tooShort }
        guard p.count < totalDigits else {
            // Người dùng nhập đủ số thì chặn đúng 1 số đó.
            return Rule(prefix: p, totalDigits: max(totalDigits, p.count))
        }
        let rule = Rule(prefix: p, totalDigits: totalDigits)
        let c = count(for: rule)
        if c > maxNumbersPerRule { throw RuleError.tooMany(c) }
        let total = totalCount(for: existing + [rule])
        if total > maxTotalNumbers { throw RuleError.totalTooMany(total) }
        return rule
    }

    // MARK: - Sinh danh sách số

    /// Trả về các khoảng số liên tiếp (Int64, dạng E.164 không dấu +),
    /// đã sắp xếp tăng dần, đã gộp và không trùng nhau.
    static func ranges(for rules: [Rule]) -> [ClosedRange<Int64>] {
        var raw: [ClosedRange<Int64>] = []
        for rule in rules where rule.enabled {
            let base = e164Prefix(rule.prefix)
            guard let baseValue = Int64(base) else { continue }
            let r = remainingDigits(for: rule)
            let factor = Int64(pow10(min(r, 9)))
            let start = baseValue * factor
            let end = start + factor - 1
            raw.append(start...end)
        }

        let sorted = raw.sorted { $0.lowerBound < $1.lowerBound }
        var merged: [ClosedRange<Int64>] = []
        for range in sorted {
            if let last = merged.last, range.lowerBound <= last.upperBound + 1 {
                merged[merged.count - 1] = last.lowerBound...max(last.upperBound, range.upperBound)
            } else {
                merged.append(range)
            }
        }
        return merged
    }

    /// Tổng số điện thoại sẽ được chặn.
    static func totalCount(for rules: [Rule]) -> Int {
        var total = 0
        for r in ranges(for: rules) {
            total += r.count
            if total > maxTotalNumbers * 4 { break }
        }
        return total
    }
}
