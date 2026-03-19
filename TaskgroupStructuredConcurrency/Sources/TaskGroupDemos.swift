import Foundation

// MARK: - Basic TaskGroup

func fetchAllUsers(ids: [Int]) async throws -> [User] {
    try await withThrowingTaskGroup(of: User.self) { group in
        for id in ids {
            group.addTask {
                try await fetchUser(id: id)
            }
        }

        var users: [User] = []
        for try await user in group {
            users.append(user)
        }
        return users
    }
}

// MARK: - Ordered Results

func fetchAllUsersOrdered(ids: [Int]) async throws -> [User] {
    try await withThrowingTaskGroup(of: (Int, User).self) { group in
        for (index, id) in ids.enumerated() {
            group.addTask {
                let user = try await fetchUser(id: id)
                return (index, user)
            }
        }

        var results: [(Int, User)] = []
        for try await result in group {
            results.append(result)
        }

        return results.sorted { $0.0 < $1.0 }.map { $0.1 }
    }
}

// MARK: - Limited Concurrency

func fetchWithLimit(ids: [Int], maxConcurrent: Int) async throws -> [User] {
    try await withThrowingTaskGroup(of: User.self) { group in
        var iterator = ids.makeIterator()
        var users: [User] = []

        for _ in 0..<min(maxConcurrent, ids.count) {
            if let id = iterator.next() {
                group.addTask { try await fetchUser(id: id) }
            }
        }

        for try await user in group {
            users.append(user)
            if let id = iterator.next() {
                group.addTask { try await fetchUser(id: id) }
            }
        }

        return users
    }
}

// MARK: - All or Fail

func fetchAllOrFail(ids: [Int]) async throws -> [User] {
    try await withThrowingTaskGroup(of: User.self) { group in
        for id in ids {
            group.addTask {
                try await fetchUser(id: id)
            }
        }

        var users: [User] = []
        for try await user in group {
            users.append(user)
        }
        return users
    }
}

// MARK: - Collect Errors

func fetchAllWithErrors(ids: [Int]) async -> ([User], [Error]) {
    await withTaskGroup(of: Result<User, Error>.self) { group in
        for id in ids {
            group.addTask {
                do {
                    return .success(try await fetchUser(id: id))
                } catch {
                    return .failure(error)
                }
            }
        }

        var users: [User] = []
        var errors: [Error] = []

        for await result in group {
            switch result {
            case .success(let user):
                users.append(user)
            case .failure(let error):
                errors.append(error)
            }
        }

        return (users, errors)
    }
}

// MARK: - Cancellation Aware

func processItems(_ items: [Item]) async throws -> [ProcessedResult] {
    try await withThrowingTaskGroup(of: ProcessedResult.self) { group in
        for item in items {
            group.addTask {
                try Task.checkCancellation()
                let processed = await expensiveProcessing(item)
                try Task.checkCancellation()
                return processed
            }
        }

        var results: [ProcessedResult] = []
        for try await result in group {
            results.append(result)
        }
        return results
    }
}

// MARK: - Timeout

func fetchWithTimeout(ids: [Int], timeout: Duration) async throws -> [User] {
    try await withThrowingTaskGroup(of: User.self) { group in
        group.addTask {
            try await Task.sleep(for: timeout)
            throw TimeoutError()
        }

        for id in ids {
            group.addTask {
                try await fetchUser(id: id)
            }
        }

        var users: [User] = []
        for try await user in group {
            users.append(user)
        }
        return users
    }
}

// MARK: - Discarding TaskGroup

func sendNotifications(to userIds: [Int]) async throws {
    try await withThrowingDiscardingTaskGroup { group in
        for id in userIds {
            group.addTask {
                try await sendNotification(to: id)
            }
        }
    }
}

// MARK: - Multi-Stage Pipeline

func processAndUpload(items: [RawItem]) async throws -> [URL] {
    let processed = try await withThrowingTaskGroup(of: ProcessedItem.self) { group in
        for item in items {
            group.addTask { try await process(item) }
        }
        return try await group.reduce(into: []) { $0.append($1) }
    }

    let urls = try await withThrowingTaskGroup(of: URL.self) { group in
        for item in processed {
            group.addTask { try await upload(item) }
        }
        return try await group.reduce(into: []) { $0.append($1) }
    }

    return urls
}

// MARK: - Race Pattern

func fetchFromMirrors(url: URL, mirrors: [URL]) async throws -> Data {
    try await withThrowingTaskGroup(of: Data.self) { group in
        for mirror in [url] + mirrors {
            group.addTask {
                try await downloadData(from: mirror)
            }
        }

        if let data = try await group.next() {
            group.cancelAll()
            return data
        }

        throw NoMirrorsAvailableError()
    }
}

// MARK: - async let

func fetchProfile() async throws -> Profile {
    async let user = fetchUser()
    async let posts = fetchPosts()
    async let followers = fetchFollowers()

    return try await Profile(user: user, posts: posts, followers: followers)
}