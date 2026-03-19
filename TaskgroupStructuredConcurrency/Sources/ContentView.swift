import SwiftUI

enum Demo: String, CaseIterable, Identifiable {
    case basicFetch = "Basic Fetch"
    case orderedFetch = "Ordered Results"
    case limitedConcurrency = "Limited Concurrency"
    case collectErrors = "Partial Errors"
    case cancellation = "Cancellation Aware"
    case timeout = "Timeout"
    case discarding = "Fire & Forget"
    case pipeline = "Multi-Stage Pipeline"
    case race = "Race (First Wins)"
    case asyncLet = "async let"

    var id: String { rawValue }

    var subtitle: String {
        switch self {
        case .basicFetch: "Fetch 8 users concurrently"
        case .orderedFetch: "Preserve input order with index tracking"
        case .limitedConcurrency: "Max 3 concurrent tasks"
        case .collectErrors: "Separate successes from failures"
        case .cancellation: "Check cancellation during processing"
        case .timeout: "Cancel all work after 300ms"
        case .discarding: "Send notifications, discard results"
        case .pipeline: "Process then upload in two stages"
        case .race: "First mirror response wins"
        case .asyncLet: "Fixed concurrent tasks with async let"
        }
    }
}

struct OutputLine: Identifiable {
    let id = UUID()
    let text: String
    var isError = false
}

struct ContentView: View {
    var body: some View {
        NavigationStack {
            List(Demo.allCases) { demo in
                NavigationLink {
                    DemoView(demo: demo)
                } label: {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(demo.rawValue)
                            .font(.headline)
                        Text(demo.subtitle)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 2)
                }
            }
            .navigationTitle("TaskGroup Demos")
        }
    }
}

struct DemoView: View {
    let demo: Demo
    @State private var output: [OutputLine] = []
    @State private var isRunning = false

    var body: some View {
        List {
            Section {
                Button {
                    Task { await run() }
                } label: {
                    HStack {
                        Image(systemName: isRunning ? "hourglass" : "play.fill")
                        Text(isRunning ? "Running..." : "Run Demo")
                    }
                }
                .disabled(isRunning)
            }

            if !output.isEmpty {
                Section("Output") {
                    ForEach(output) { line in
                        Text(line.text)
                            .font(.system(.caption, design: .monospaced))
                            .foregroundStyle(line.isError ? .red : .primary)
                    }
                }
            }
        }
        .navigationTitle(demo.rawValue)
    }

    @MainActor
    func run() async {
        isRunning = true
        output = []
        let start = CFAbsoluteTimeGetCurrent()

        do {
            switch demo {
            case .basicFetch:
                let users = try await fetchAllUsers(ids: Array(1...8))
                output.append(OutputLine(text: "Fetched \(users.count) users:"))
                for user in users {
                    output.append(OutputLine(text: "  \(user.name) (id: \(user.id))"))
                }
                output.append(OutputLine(text: "Note: order may vary between runs"))

            case .orderedFetch:
                let ids = Array(1...8)
                let users = try await fetchAllUsersOrdered(ids: ids)
                output.append(OutputLine(text: "Fetched \(users.count) users in input order:"))
                for (i, user) in users.enumerated() {
                    output.append(OutputLine(text: "  [\(i)] \(user.name) (id: \(user.id))"))
                }

            case .limitedConcurrency:
                let users = try await fetchWithLimit(ids: Array(1...8), maxConcurrent: 3)
                output.append(OutputLine(text: "Fetched \(users.count) users (max 3 at a time):"))
                for user in users {
                    output.append(OutputLine(text: "  \(user.name) (id: \(user.id))"))
                }

            case .collectErrors:
                let ids = [1, 2, 999, 3, 999, 4]
                let (users, errors) = await fetchAllWithErrors(ids: ids)
                output.append(OutputLine(text: "Input IDs: \(ids)"))
                output.append(OutputLine(text: "\(users.count) succeeded:"))
                for user in users {
                    output.append(OutputLine(text: "  \(user.name) (id: \(user.id))"))
                }
                if !errors.isEmpty {
                    output.append(OutputLine(text: "\(errors.count) failed:", isError: true))
                    for error in errors {
                        output.append(OutputLine(text: "  \(error.localizedDescription)", isError: true))
                    }
                }

            case .cancellation:
                let items = (1...5).map { Item(id: $0, value: "Task \($0)") }
                let results = try await processItems(items)
                output.append(OutputLine(text: "Processed \(results.count) items:"))
                for result in results {
                    output.append(OutputLine(text: "  \(result.value)"))
                }

            case .timeout:
                do {
                    let users = try await fetchWithTimeout(
                        ids: Array(1...20),
                        timeout: .milliseconds(300)
                    )
                    output.append(OutputLine(text: "Fetched all \(users.count) users in time"))
                } catch is TimeoutError {
                    output.append(OutputLine(text: "Timed out after 300ms", isError: true))
                    output.append(OutputLine(text: "Remaining tasks were cancelled"))
                }

            case .discarding:
                try await sendNotifications(to: Array(1...5))
                output.append(OutputLine(text: "Sent 5 notifications"))
                output.append(OutputLine(text: "Results discarded (DiscardingTaskGroup)"))

            case .pipeline:
                let items = (1...4).map { RawItem(id: $0, data: "Item \($0)") }
                let urls = try await processAndUpload(items: items)
                output.append(OutputLine(text: "Stage 1: Processed \(items.count) items"))
                output.append(OutputLine(text: "Stage 2: Uploaded to \(urls.count) URLs:"))
                for url in urls {
                    output.append(OutputLine(text: "  \(url.absoluteString)"))
                }

            case .race:
                let primary = URL(string: "https://primary.example.com/file")!
                let mirrors = [
                    URL(string: "https://mirror1.example.com/file")!,
                    URL(string: "https://mirror2.example.com/file")!,
                    URL(string: "https://mirror3.example.com/file")!,
                ]
                let data = try await fetchFromMirrors(url: primary, mirrors: mirrors)
                let text = String(data: data, encoding: .utf8) ?? "binary data"
                output.append(OutputLine(text: "First response:"))
                output.append(OutputLine(text: "  \(text)"))
                output.append(OutputLine(text: "Other mirrors cancelled"))

            case .asyncLet:
                let profile = try await fetchProfile()
                output.append(OutputLine(text: "User: \(profile.user.name)"))
                let postList = profile.posts.joined(separator: ", ")
                output.append(OutputLine(text: "Posts: \(postList)"))
                let followerNames = profile.followers.map(\.name).joined(separator: ", ")
                output.append(OutputLine(text: "Followers: \(followerNames)"))
                output.append(OutputLine(text: "All fetched concurrently via async let"))
            }
        } catch {
            output.append(OutputLine(text: "Error: \(error.localizedDescription)", isError: true))
        }

        let elapsed = CFAbsoluteTimeGetCurrent() - start
        output.append(OutputLine(text: String(format: "\nCompleted in %.3fs", elapsed)))
        isRunning = false
    }
}

#Preview {
    ContentView()
}