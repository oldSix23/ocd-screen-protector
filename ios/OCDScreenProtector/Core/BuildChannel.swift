import Foundation

/// 编译期分发渠道标识。
/// Sideload 构型定义 `SIDELOAD_BUILD`，AppStore 构型彻底不编入侧载专属代码。
enum BuildChannel: String {
    case sideload
    case appStore

    static var current: BuildChannel {
        #if SIDELOAD_BUILD
        return .sideload
        #else
        return .appStore
        #endif
    }

    var displayName: String {
        switch self {
        case .sideload:
            return "侧载极客版"
        case .appStore:
            return "商店标准版"
        }
    }
}
