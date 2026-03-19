import Foundation

func fetchUser(id: Int) async throws -> User {
    try await Task.sleep(for: .milliseconds(Int.random(in: 100...500)))
    if id == 999 {
        throw ServiceError.notFound(id: id)
    }
    let names = ["Alice", "Bob", "Charlie", "Diana", "Eve", "Frank", "Grace", "Hank", "Ivy", "Jack"]
    return User(id: id, name: names[id % names.count])
}

func fetchUser() async throws -> User {
    try await fetchUser(id: 1)
}

func fetchPosts() async throws -> [String] {
    try await Task.sleep(for: .milliseconds(Int.random(in: 100...300)))
    return ["Hello World", "Swift Concurrency", "TaskGroup Patterns"]
}

func fetchFollowers() async throws -> [User] {
    try await Task.sleep(for: .milliseconds(Int.random(in: 100...400)))
    return [User(id: 10, name: "Follower A"), User(id: 11, name: "Follower B")]
}

func sendNotification(to id: Int) async throws {
    try await Task.sleep(for: .milliseconds(Int.random(in: 50...200)))
}

func expensiveProcessing(_ item: Item) async -> ProcessedResult {
    try? await Task.sleep(for: .milliseconds(Int.random(in: 200...600)))
    return ProcessedResult(id: item.id, value: "Processed: \(item.value)")
}

func process(_ item: RawItem) async throws -> ProcessedItem {
    try await Task.sleep(for: .milliseconds(Int.random(in: 100...300)))
    return ProcessedItem(id: item.id, value: "Processed: \(item.data)")
}

func upload(_ item: ProcessedItem) async throws -> URL {
    try await Task.sleep(for: .milliseconds(Int.random(in: 100...300)))
    return URL(string: "https://example.com/uploads/\(item.id)")!
}

func downloadData(from url: URL) async throws -> Data {
    try await Task.sleep(for: .milliseconds(Int.random(in: 100...800)))
    return Data("Downloaded from \(url.absoluteString)".utf8)
}