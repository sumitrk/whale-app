import Foundation

enum MeetingAttendeeSummary {
    static func text(for attendees: [String]) -> String? {
        let names = attendees.map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        switch names.count {
        case 0: return nil
        case 1: return names[0]
        case 2: return "\(names[0]) & \(names[1])"
        case 3: return "\(names[0]), \(names[1]) & \(names[2])"
        default:
            let others = names.count - 2
            return "\(names[0]), \(names[1]) & \(others) others"
        }
    }
}
