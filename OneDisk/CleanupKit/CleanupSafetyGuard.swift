import Foundation

/*
 Adapted from Mac Sai's SafetyGuard.swift:
 https://github.com/iliyami/MacSai/blob/8c66f547bb1ed6abaff15c592f5ab01b86d65d42/Sources/MacCleanKit/SafetyGuard.swift

 Copyright (c) 2026, Mac Sai Contributors
 Licensed under the BSD 3-Clause License. See THIRD_PARTY_NOTICES.md.

 OneDisk changes:
 - Removes Mac Sai localization and app-uninstall behavior.
 - Accepts an injectable protected-path policy and batch limit.
 - Keeps candidate validation independent from file deletion.
 */
nonisolated struct CleanupSafetyGuard: Sendable {
    nonisolated enum SafetyError: Error, Equatable, Sendable {
        case protectedPath(String)
        case tooManyCandidates(Int)
        case symlinkTarget(String)
        case sipProtected(String)
        case invalidPath(String)
    }

    private let maximumCandidateCount: Int
    private let canonicalProtectedPaths: Set<String>

    nonisolated init(
        maximumCandidateCount: Int = 10_000,
        protectedPaths: Set<String> = [
            "/System",
            "/usr",
            "/bin",
            "/sbin",
            "/Library/Apple",
            "/private/var/db",
        ]
    ) {
        self.maximumCandidateCount = maximumCandidateCount
        canonicalProtectedPaths = Set(
            protectedPaths.map(Self.canonicalizeMacOSFirmlinks)
        )
    }

    nonisolated func validateCandidates(_ urls: [URL]) throws {
        guard urls.count <= maximumCandidateCount else {
            throw SafetyError.tooManyCandidates(urls.count)
        }

        for url in urls {
            try validatePath(url)
        }
    }

    nonisolated func validatePath(_ url: URL) throws {
        let original = url.path(percentEncoded: false)
        guard !original.isEmpty, !original.contains("\0") else {
            throw SafetyError.invalidPath(original.isEmpty ? "(empty)" : original)
        }

        let resolvedPath = url.resolvingSymlinksInPath().path(percentEncoded: false)
        let originalCanonical = Self.canonicalizeMacOSFirmlinks(original)
        let resolvedCanonical = Self.canonicalizeMacOSFirmlinks(resolvedPath)

        if resolvedCanonical == "/System" || resolvedCanonical.hasPrefix("/System/") {
            throw SafetyError.sipProtected(resolvedPath)
        }

        for protectedPath in canonicalProtectedPaths {
            if resolvedCanonical == protectedPath || resolvedCanonical.hasPrefix(protectedPath + "/") {
                throw SafetyError.protectedPath(resolvedPath)
            }
        }

        if originalCanonical != resolvedCanonical {
            let originalComponents = originalCanonical.components(separatedBy: "/")
            let resolvedComponents = resolvedCanonical.components(separatedBy: "/")
            if originalComponents.prefix(3) != resolvedComponents.prefix(3) {
                throw SafetyError.symlinkTarget(resolvedPath)
            }
        }
    }

    nonisolated static func canonicalizeMacOSFirmlinks(_ path: String) -> String {
        for firmlink in ["var", "tmp", "etc"] {
            let privatePrefix = "/private/\(firmlink)"
            if path == privatePrefix {
                return "/\(firmlink)"
            }
            if path.hasPrefix(privatePrefix + "/") {
                return "/\(firmlink)" + path.dropFirst(privatePrefix.count)
            }
        }
        return path
    }
}
