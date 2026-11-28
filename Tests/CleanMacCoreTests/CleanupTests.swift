import Foundation
import Testing
@testable import CleanMacCore

@Test func movesOnlySelectedUnchangedFilesAndDeduplicates() throws {
    let f = try Fixture()
    let selected = try f.file("Library/Caches/selected")
    let untouched = try f.file("Library/Caches/untouched")
    let policy = ScanPolicy(home: f.home)
    let items = Scanner(policy: policy).scan(now: f.now).items
    let item = try #require(items.first { $0.url == selected })
    var moved: [URL] = []
    let report = CleanupService(policy: policy).moveToTrash([item, item], now: f.now) { moved.append($0) }
    #expect(moved == [selected])
    #expect(report.moved == [item])
    #expect(report.bytes == 16)
    #expect(report.failures.isEmpty)
    #expect(f.fm.fileExists(atPath: untouched.path))
}

@Test func wholeCacheFolderMovesOnceAfterIdentityRecheckEvenWhenContentsChange() throws {
    let f = try Fixture()
    let file = try f.file("Library/Caches/com.example/data")
    let policy = ScanPolicy(home: f.home)
    let item = try #require(Scanner(policy: policy).scan(now: f.now).items.first)
    try Data("rewritten while running".utf8).write(to: file)
    _ = try f.file("Library/Caches/com.example/new-entry", daysOld: 0)
    var moved: [URL] = []
    let report = CleanupService(policy: policy).moveToTrash([item, item], now: f.now) { moved.append($0) }
    #expect(moved == [item.url] && report.moved == [item] && report.failures.isEmpty)
}

@Test func replacedLinkedOrForgedCacheFoldersNeverReachTrash() throws {
    let f = try Fixture()
    _ = try f.file("Library/Caches/replaced/data")
    _ = try f.file("Library/Caches/linked/data")
    let nested = try f.file("Library/Caches/kept/nested/data")
    let outside = try f.file("Documents/private/data")
    let policy = ScanPolicy(home: f.home)
    let items = Scanner(policy: policy).scan(now: f.now).items
    let replaced = try #require(items.first { $0.url.lastPathComponent == "replaced" })
    let linked = try #require(items.first { $0.url.lastPathComponent == "linked" })
    let kept = try #require(items.first { $0.url.lastPathComponent == "kept" })
    try f.fm.removeItem(at: replaced.url)
    _ = try f.file("Library/Caches/replaced/data")
    try f.fm.removeItem(at: linked.url)
    try f.fm.createSymbolicLink(at: linked.url, withDestinationURL: outside.deletingLastPathComponent())
    let snapshot = try FileMetadata.read(nested.deletingLastPathComponent()).snapshot
    let forgedNested = ScanItem(url: nested.deletingLastPathComponent(), category: .caches, snapshot: snapshot, isDirectory: true)
    let forgedOutside = ScanItem(url: outside.deletingLastPathComponent(), category: .caches,
        snapshot: try FileMetadata.read(outside.deletingLastPathComponent()).snapshot, isDirectory: true)
    let wrongCategory = ScanItem(url: kept.url, category: .logs, snapshot: kept.snapshot, isDirectory: true)
    var attempts = 0
    let report = CleanupService(policy: policy).moveToTrash([replaced, linked, forgedNested, forgedOutside, wrongCategory], now: f.now) { _ in attempts += 1 }
    #expect(attempts == 0 && report.moved.isEmpty && report.failures.count == 5)
}
