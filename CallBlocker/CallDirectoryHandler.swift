import Foundation
import CallKit

/// Extension chặn cuộc gọi: đọc danh sách đầu số từ App Group,
/// sinh ra các số đầy đủ và nạp cho iOS.
class CallDirectoryHandler: CXCallDirectoryProvider {

    override func beginRequest(with context: CXCallDirectoryExtensionContext) {
        context.delegate = self

        let rules = SharedStore.loadRules().filter { $0.enabled }
        let ranges = PrefixEngine.ranges(for: rules)

        guard !ranges.isEmpty else {
            context.completeRequest()
            return
        }

        // iOS yêu cầu số nạp vào phải tăng dần.
        // Dùng API "next sequential" cho các số liền nhau để nạp nhanh hơn nhiều.
        for range in ranges {
            context.addBlockingEntry(with: CXCallDirectoryPhoneNumber(range.lowerBound))
            if range.lowerBound < range.upperBound {
                var number = range.lowerBound + 1
                while number <= range.upperBound {
                    context.addBlockingEntry(withNextSequentialPhoneNumber: CXCallDirectoryPhoneNumber(number))
                    if number == Int64.max { break }
                    number += 1
                }
            }
        }

        context.completeRequest()
    }
}

extension CallDirectoryHandler: CXCallDirectoryExtensionContextDelegate {

    func requestFailed(for extensionContext: CXCallDirectoryExtensionContext, withError error: Error) {
        // iOS sẽ hiển thị trạng thái lỗi trong phần Cài đặt > Gọi bị chặn.
        NSLog("HoangAnhCALL: request failed - \(error.localizedDescription)")
    }
}
