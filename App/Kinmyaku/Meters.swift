#if DEBUG || MEASURE
import Darwin
import Foundation
import Metal
import QuartzCore
import Synchronization

/// Outside, because a hook for C cannot hold on to anything.
nonisolated(unsafe) private var allocationCount = 0
nonisolated(unsafe) private var allocatedBytes = 0
nonisolated(unsafe) private var countedThread = pthread_self()

/// What the system says about this process.
enum Meters {
    /// The memory the system counts against the app, now and at its highest, in megabytes.
    static var footprint: (now: Double, peak: Double) {
        var info = task_vm_info_data_t()
        var count = mach_msg_type_number_t(MemoryLayout<task_vm_info_data_t>.size / MemoryLayout<natural_t>.size)
        let result = withUnsafeMutablePointer(to: &info) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), $0, &count) }
        }
        guard result == KERN_SUCCESS else { return (.nan, .nan) }
        return (Double(info.phys_footprint) / 1_048_576, Double(info.ledger_phys_footprint_peak) / 1_048_576)
    }

    /// All that the graphics chip holds for this app, in megabytes. The simulator says 0.
    @MainActor static var graphicsMemory: Double { Double(device?.currentAllocatedSize ?? 0) / 1_048_576 }
    @MainActor private static let device = MTLCreateSystemDefaultDevice()

    /// The results so far, also on the phone itself, in case the cable or the console lets go.
    @MainActor private static let results: FileHandle? = {
        let file = URL.cachesDirectory.appending(path: "results.txt")
        FileManager.default.createFile(atPath: file.path, contents: nil)
        return try? FileHandle(forWritingTo: file)
    }()

    @MainActor static func say(_ line: String) {
        print(line)
        fflush(stdout)
        try? results?.write(contentsOf: Data((line + "\n").utf8))
    }

    // Since the last time somebody asked: how long the main thread waited while drawing, and what each frame took the graphics chip.
    @MainActor private static var waits = 0.0
    /// Pictures left out on purpose. See PictureQueue.
    @MainActor static var skips = 0
    private static let graphics = Mutex<[Double]>([])

    @MainActor static func waiting<Result>(_ body: () -> Result) -> Result {
        let start = CACurrentMediaTime()
        defer { waits += CACurrentMediaTime() - start }
        return body()
    }

    @MainActor static func takeWaits() -> Double {
        defer { waits = 0 }
        return waits
    }

    // How long the main thread had nothing to do. The rest of the time between two frames goes to the game, the display over it and the system.
    @MainActor private static var idle = 0.0, restStart: Double?

    /// Starts to watch when the main thread rests.
    @MainActor static func watchRests() {
        func watch(_ activity: CFRunLoopActivity, _ order: CFIndex, _ body: @escaping @MainActor () -> Void) {
            let observer = CFRunLoopObserverCreateWithHandler(nil, activity.rawValue, true, order) { _, _ in MainActor.assumeIsolated(body) }
            CFRunLoopAddObserver(CFRunLoopGetMain(), observer, .commonModes)
        }
        // Last of all before a rest, after the display has been sent off, and first of all after it.
        watch(.beforeWaiting, .max) { restStart = CACurrentMediaTime() }
        watch(.afterWaiting, .min) {
            if let start = restStart { idle += CACurrentMediaTime() - start }
            restStart = nil
        }
    }

    @MainActor static func takeIdle() -> Double {
        defer { idle = 0 }
        return idle
    }

    // What the main thread did in this frame, and what was loaded or let go lately, to find out why a frame came late.
    @MainActor private static var laps: [(name: String, seconds: Double)] = [], lapStart = 0.0
    @MainActor private static var events: [(time: Double, name: String)] = []

    @MainActor static func beginLaps() { (laps, lapStart) = ([], CACurrentMediaTime()) }
    /// Everything since the last lap was this.
    @MainActor static func lap(_ name: String) {
        let now = CACurrentMediaTime()
        laps.append((name, now - lapStart))
        lapStart = now
    }

    @MainActor static func happened(_ name: String) {
        guard Soak.current != nil else { return }
        let now = CACurrentMediaTime()
        events.removeAll { now - $0.time > 0.3 }
        events.append((now, name))
    }

    /// The longest laps of this frame, and what happened just before it ended.
    @MainActor static var story: String {
        let now = CACurrentMediaTime()
        let slow = laps.filter { $0.seconds > 0.001 }.map { String(format: "\($0.name) %.1f", $0.seconds * 1000) }
        return (slow + events.filter { now - $0.time < 0.15 }.map { String(format: "\($0.name) %.0f ms ago", (now - $0.time) * 1000) }).joined(separator: ", ")
    }

    /// When each picture was really on the screen, and when work on it began.
    private static let shown = Mutex<[(at: Double, began: Double)]>([])

    static func watch(_ drawable: any MTLDrawable) {
        let began = CACurrentMediaTime()
        // The simulator cannot tell.
        #if !targetEnvironment(simulator)
        drawable.addPresentedHandler { one in
            let at = one.presentedTime
            shown.withLock { $0.append((at, began)) }
        }
        #endif
    }

    /// How often the screen kept a picture too long, how many were never shown, and the time from the work on a picture to the screen.
    static func screenReport(rate: Double) -> String {
        let all = shown.withLock { $0 }, seen = all.filter { $0.at > 0 }.sorted { $0.at < $1.at }
        guard seen.count > 200 else { return "screen: too few pictures" }
        // The first second loads things.
        let gaps = zip(seen.dropFirst(120), seen.dropFirst(121)).map { (at: $0.at, length: $1.at - $0.at) }, late = gaps.filter { $0.length * rate > 1.5 }
        let ages = seen.dropFirst(120).map { $0.at - $0.began }.sorted()
        var runs: [(at: Double, count: Int, last: Double)] = []
        for one in late {
            if let last = runs.last, one.at - last.last < 0.06 { runs[runs.count - 1] = (last.at, last.count + 1, one.at) } else { runs.append((one.at, 1, one.at)) }
        }
        return "screen: \(seen.count) pictures, \(late.count) held too long, \(all.count - seen.count) never shown, "
            + String(format: "from the start of the work to the screen %.1f / %.1f / %.1f ms, longest rows of held ones ", ages[ages.count / 2] * 1000, ages[ages.count * 95 / 100] * 1000, ages.last! * 1000)
            + runs.map(\.count).sorted(by: >).prefix(6).map(String.init).joined(separator: " ")
    }

    static func note(_ buffer: any MTLCommandBuffer) {
        guard buffer.status == .completed else { return }
        let seconds = buffer.gpuEndTime - buffer.gpuStartTime
        graphics.withLock { $0.append(seconds) }
    }

    static func takeGraphics() -> [Double] {
        graphics.withLock { list in
            defer { list.removeAll(keepingCapacity: true) }
            return list
        }
    }

    /// Seconds since the system started this process.
    static var age: Double {
        var info = kinfo_proc(), size = MemoryLayout<kinfo_proc>.stride
        var name: [Int32] = [CTL_KERN, KERN_PROC, KERN_PROC_PID, getpid()]
        guard sysctl(&name, 4, &info, &size, nil, 0) == 0 else { return .nan }
        let start = info.kp_proc.p_starttime
        return Date.now.timeIntervalSince1970 - Double(start.tv_sec) - Double(start.tv_usec) / 1_000_000
    }

    /// When the title was first there, in seconds after the start.
    @MainActor static var titleAge: Double?

    /// What the processor has done for this app so far. Milliseconds say little about whether something got cheaper, because
    /// the system runs the processor slower when there is less to do.
    static var work: (instructions: Double, cycles: Double) {
        // Swift does not know this function on iOS, but it is there.
        typealias Ask = @convention(c) (Int32, Int32, UnsafeMutableRawPointer) -> Int32
        guard let symbol = dlsym(UnsafeMutableRawPointer(bitPattern: -2), "proc_pid_rusage") else { return (.nan, .nan) }
        // The places of the two numbers in `rusage_info_v4`, which has 37.
        var info = [UInt64](repeating: 0, count: 64)
        guard info.withUnsafeMutableBytes({ unsafeBitCast(symbol, to: Ask.self)(getpid(), 4, $0.baseAddress!) }) == 0 else { return (.nan, .nan) }
        return (Double(info[31]), Double(info[32]))
    }

    /// Counts what `body` allocates on this thread. Uses the hook that Instruments uses, which makes everything slower, so never time this.
    static func allocations(_ body: () -> Void) -> (count: Int, bytes: Int) {
        typealias Hook = @convention(c) (UInt32, UInt, UInt, UInt, UInt, UInt32) -> Void
        guard let symbol = dlsym(UnsafeMutableRawPointer(bitPattern: -2), "malloc_logger") else { return (-1, -1) }
        let hook = symbol.assumingMemoryBound(to: Hook?.self)
        (allocationCount, allocatedBytes, countedThread) = (0, 0, pthread_self())
        // The kinds are 2 for new memory, 4 for freed and 8 when the first number is the zone.
        hook.pointee = { kind, first, second, third, _, _ in
            guard kind & 2 != 0, pthread_equal(pthread_self(), countedThread) != 0 else { return }
            allocationCount += 1
            allocatedBytes += Int(kind & 4 != 0 ? third : kind & 8 != 0 ? second : first)
        }
        body()
        hook.pointee = nil
        return (allocationCount, allocatedBytes)
    }
}
#endif
