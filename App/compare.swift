// Holds the pictures of `-stills 1` from two versions of the game against each other:
//   swiftc -O App/compare.swift -o .build/compare && .build/compare BEFORE AFTER [DIFFERENCES]
// Prints the largest difference of any colour in each picture, of 255, and how many pixels differ by more than 1, 4 and 16.
// Pictures of the differences, eight times as strong, go to the last folder as raw files like the others.
import Foundation

let arguments = CommandLine.arguments
guard arguments.count > 2 else { print("compare BEFORE AFTER [DIFFERENCES]"); exit(2) }
let before = URL(filePath: arguments[1]), after = URL(filePath: arguments[2]), out = arguments.count > 3 ? URL(filePath: arguments[3]) : nil
if let out { try FileManager.default.createDirectory(at: out, withIntermediateDirectories: true) }
var worst = 0, over = [0, 0, 0], all = 0
for name in try FileManager.default.contentsOfDirectory(atPath: before.path).sorted() where name.hasSuffix(".bgra") {
    guard let a = try? Data(contentsOf: before.appending(path: name)), let b = try? Data(contentsOf: after.appending(path: name)), a.count == b.count else {
        print("\(name) is missing or has another size")
        exit(1)
    }
    var most = 0, counts = [0, 0, 0], picture = [UInt8](repeating: 255, count: out == nil ? 0 : a.count)
    a.withUnsafeBytes { a in
        b.withUnsafeBytes { b in
            for pixel in stride(from: 0, to: a.count, by: 4) {
                var largest = 0
                for i in pixel..<pixel + 3 {
                    let difference = abs(Int(a[i]) - Int(b[i]))
                    largest = max(largest, difference)
                    if out != nil { picture[i] = UInt8(min(difference * 8, 255)) }
                }
                most = max(most, largest)
                if largest > 1 { counts[0] += 1 }
                if largest > 4 { counts[1] += 1 }
                if largest > 16 { counts[2] += 1 }
            }
        }
    }
    if most > 0 { print("\(name): at most \(most), over 1: \(counts[0]), over 4: \(counts[1]), over 16: \(counts[2])") }
    if let out, most > 1 { try Data(picture).write(to: out.appending(path: name)) }
    worst = max(worst, most)
    for i in 0..<3 { over[i] += counts[i] }
    all += a.count / 4
}
print("all: at most \(worst), of \(all) pixels over 1: \(over[0]), over 4: \(over[1]), over 16: \(over[2])")
