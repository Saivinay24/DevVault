import Foundation

extension Date {
    /// Returns a relative description like "3 months ago"
    var relativeDescription: String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .full
        return formatter.localizedString(for: self, relativeTo: Date())
    }

    /// Returns how many days ago this date was
    var daysAgo: Int {
        Calendar.current.dateComponents([.day], from: self, to: Date()).day ?? 0
    }

    /// Whether this date is more than N days ago
    func isOlderThan(days: Int) -> Bool {
        daysAgo > days
    }
}
