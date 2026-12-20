# Blocking calls: files, keychain, child processes, pipes

Read it when async code calls something synchronous that blocks or waits: file I/O, encoding, a keychain call, a child
process, a pipe, a semaphore.

## Files and keychain calls: a `@concurrent` function

Synchronous file I/O and encoding of a large value in main-actor code block the UI while they run; a file write keeps
the CPU low, so a CPU profile hides it (Apple's `xctrace` calls this a blocked hang). Move the encode and the write into
a `@concurrent` function, as Apple's document readers and writers do, after copying the state on the main actor. When
saves can overlap, keep them in order: two unstructured write tasks can finish in either order and leave the older
snapshot on disk. Chain each save on the previous one, or route the writes through one actor:

```swift
nonisolated struct SnapshotFile {
    let url: URL
    @concurrent func write(_ snapshots: [Snapshot]) async throws {
        try PropertyListEncoder().encode(snapshots).write(to: url, options: .atomic)
    }
}

// In the @MainActor model:
func save() {
    let snapshots = self.snapshots
    lastSave = Task { [previous = lastSave, file] in
        _ = await previous?.result                // the previous write finishes first
        try await file.write(snapshots)
    }
}
```

Keychain calls block the calling thread too: Apple's pages for `SecItemAdd`, `SecItemCopyMatching`, `SecItemUpdate`
and `SecItemDelete` say so and recommend a background queue or an `async` function. Here that function is
`@concurrent`: a plain `async` one runs on the caller's actor under NonisolatedNonsendingByDefault, the main actor
included. A call on an item protected by a `SecAccessControl` is the exception (next section).

## Waits that end only when something else acts: never on the pool

`@concurrent` functions, and tasks and actors with no executor of their own, run on the global concurrent executor, a
fixed pool of threads (10 on a 10-core Mac). Its documentation rules out blocking operations that do not guarantee
forward progress, because they keep other tasks from running
([globalConcurrentExecutor](https://developer.apple.com/documentation/swift/globalconcurrentexecutor)).
A file read ends on its own; these waits end only when another process or the person acts, and each holds a pool
thread until then:

- `Process.waitUntilExit()` (macOS);
- a blocking read from a pipe or socket, such as `readDataToEndOfFile()` or `readToEnd()`;
- a keychain call on an item protected by a `SecAccessControl` (`.userPresence`, biometry): the SDK says such calls
  can block while the authentication UI is shown, so the call waits for the person.

They compile with no diagnostic. On a 10-core Mac, 40 child processes of 1 s each took 4 s when tasks waited for
them, and a 100 ms `Task.sleep` in another task took 4 s: every other task on the pool waited. Instead:

- Bridge the system's callback with a continuation (`Process.terminationHandler`, below), or read a pipe with
  `FileHandle.bytes` (40 pipes: 1 s, and the other task's sleep took 0.1 s).
- With no callback or async form, run the call on a `DispatchQueue` of its own and resume a continuation there.
- Never poll for what the system signals (`while process.isRunning { try await Task.sleep(…) }`): a network path
  comes from `NWPathMonitor`, a change to a file from a dispatch source.

```swift
nonisolated func run(_ process: Process) async throws -> Int32 {   // macOS
    try await withTaskCancellationHandler {
        try await withCheckedThrowingContinuation { continuation in
            process.terminationHandler = { continuation.resume(returning: $0.terminationStatus) }  // before run()
            do { try process.run() } catch {
                process.terminationHandler = nil
                continuation.resume(throwing: error)
                return
            }
            if Task.isCancelled { process.terminate() }       // cancelled before it was running
        }
    } onCancel: {
        if process.isRunning { process.terminate() }          // before launch, terminate() raises an exception
    }
}
```

## Never wait for async work synchronously

Never make async work synchronous by starting a `Task` and waiting for it with a `DispatchSemaphore` or a
`DispatchGroup`. The compiler rejects `wait()`, `NSLock.lock()`, `Thread.current` and `Thread.isMainThread` only inside
async code ("unavailable from asynchronous contexts"), so a synchronous wrapper compiles cleanly. Called on the main
actor, its `Task` inherits the main actor that `wait()` is blocking and never runs (a 2 s timeout expired every
time); with `Task { @concurrent in … }` it finishes, but the UI is frozen for the whole wait. Make the caller `async`,
or start a `Task` that delivers the result when it has it.

See also `tasks-and-cancellation.md`, `bridging.md` and Apple's `xctrace` (blocked hangs).
