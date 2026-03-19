import Foundation

struct User: Identifiable, Sendable {
    let id: Int
    let name: String
}

struct Item: Identifiable, Sendable {
    let id: Int
    let value: String
}

struct ProcessedResult: Identifiable, Sendable {
    let id: Int
    let value: String
}

struct RawItem: Identifiable, Sendable {
    let id: Int
    let data: String
}

struct ProcessedItem: Identifiable, Sendable {
    let id: Int
    let value: String
}

struct Profile: Sendable {
    let user: User
    let posts: [String]
    let followers: [User]
}

struct TimeoutError: Error, LocalizedError {
    var errorDescription: String? { "Operation timed out" }
}

struct NoMirrorsAvailableError: Error, LocalizedError {
    var errorDescription: String? { "No mirrors available" }
}

enum ServiceError: Error, LocalizedError {
    case notFound(id: Int)
    case networkFailure

    var errorDescription: String? {
        switch self {
        case .notFound(let id): "User \(id) not found"
        case .networkFailure: "Network failure"
        }
    }
}