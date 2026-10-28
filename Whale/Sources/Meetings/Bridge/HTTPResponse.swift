import Foundation

struct HTTPResponse: Sendable {
    var status: Int
    var body: Data
    var contentType = "application/json"

    static func json(_ object: Any, status: Int = 200) -> HTTPResponse {
        let data = (try? JSONSerialization.data(withJSONObject: object)) ?? Data("{}".utf8)
        return HTTPResponse(status: status, body: data)
    }

    static let accepted = HTTPResponse(status: 202, body: Data())
    static let notFound = HTTPResponse(status: 404, body: Data("{\"error\":\"not found\"}".utf8))
    static let unauthorized = HTTPResponse(status: 401, body: Data("{\"error\":\"unauthorized\"}".utf8))

    var serialized: Data {
        let reason = switch status {
        case 200: "OK"
        case 202: "Accepted"
        case 204: "No Content"
        case 401: "Unauthorized"
        case 404: "Not Found"
        default: "Error"
        }
        var head = "HTTP/1.1 \(status) \(reason)\r\n"
        head += "Content-Type: \(contentType)\r\n"
        head += "Content-Length: \(body.count)\r\n"
        head += "Connection: close\r\n\r\n"
        return Data(head.utf8) + body
    }
}
