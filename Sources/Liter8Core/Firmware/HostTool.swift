import Foundation

/// Locate host command-line tools without assuming a Unix shell or install layout.
enum HostTool {
    /// macOS fallback locations. PATH and Liter8's bundled tools always win.
    #if os(Windows)
    static let platformBinaryDirectories: [String] = []
    private static let executableExtensions = [".exe", ""]
    private static let pathListSeparator = ";"
    #else
    static let platformBinaryDirectories = ["/opt/homebrew/bin", "/usr/local/bin"]
    private static let executableExtensions = [""]
    private static let pathListSeparator = ":"
    #endif

    /// Liter8's own tools/, resolved once.
    private static let bundledToolsDirectory: String? =
        try? Liter8Resources.resolve().toolsDirectory.path

    /// Every directory searched, in order, with duplicates removed.
    static func searchPath() -> [String] {
        let fromEnvironment = (ProcessInfo.processInfo.environment["PATH"] ?? "")
            .split(separator: pathListSeparator.first ?? ":")
            .map(String.init)
            .filter { !$0.isEmpty }
        let candidates = fromEnvironment
            + [bundledToolsDirectory].compactMap { $0 }
            + platformBinaryDirectories
        var seen = Set<String>()
        return candidates.filter { seen.insert($0).inserted }
    }

    /// Resolve a tool, accounting for Windows executable suffixes.
    static func locate(_ name: String, requiringRunnable runnable: Bool = false) -> URL? {
        let fileManager = FileManager.default
        let names = name.hasSuffix(".exe") || name.contains(".")
            ? [name]
            : executableExtensions.map { name + $0 }

        for directory in searchPath() {
            for candidateName in names {
                let candidate = URL(fileURLWithPath: directory).appendingPathComponent(candidateName)
                guard fileManager.isExecutableFile(atPath: candidate.path) else { continue }
                if !runnable || canExecute(candidate) { return candidate }
            }
        }
        return nil
    }

    /// Can this binary be launched at all on this host?
    private static func canExecute(_ executable: URL) -> Bool {
        let process = Process()
        process.executableURL = executable
        process.arguments = ["--version"]
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        do {
            try process.run()
        } catch {
            return false
        }
        process.waitUntilExit()
        return process.terminationReason == .exit
    }

    /// Same as locate, but includes the directories actually searched.
    static func require(_ name: String, installHint: String) throws -> URL {
        guard let found = locate(name) else {
            throw PatchfinderError.invalidFixture(
                """
                required host tool not found: \(name)
                  install it with: \(installHint)
                  searched: \(searchPath().joined(separator: ", "))
                """
            )
        }
        return found
    }
}
