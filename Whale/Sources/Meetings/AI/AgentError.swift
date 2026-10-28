import Foundation

enum AgentError: LocalizedError {
    case notInstalled(String)
    case failed(String)
    case empty

    var errorDescription: String? {
        switch self {
        case .notInstalled(let tool): "\(tool) isn't installed, or Whale can't find it on your PATH."
        case .failed(let message): message
        case .empty: "The model returned nothing."
        }
    }
}
