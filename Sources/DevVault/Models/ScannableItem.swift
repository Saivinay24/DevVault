import Foundation

/// Protocol for all scannable items in DevVault
protocol ScannableItem: Identifiable, ObservableObject {
    var id: UUID { get }
    var path: String { get }
    var size: Int64 { get }
    var status: ItemStatus { get }
    var explanation: String { get }
    var isSelected: Bool { get set }
    var isSystemProtected: Bool { get }
    var displayName: String { get }
}

extension ScannableItem {
    var isSystemProtected: Bool {
        status == .system
    }
}
