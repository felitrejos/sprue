// What a running app costs: processor time, instructions, energy, wakeups and memory.
//
//     swiftc -O cost.swift -o cost
//     ./cost <pid> [seconds] [runs]
//
// It reads the kernel's own counters for the process, so it needs no root and adds nothing to
// the app. Work another process does for the app, such as WindowServer's drawing, isn't in it.
import Darwin
import Foundation

struct Reading {
    let time = DispatchTime.now().uptimeNanoseconds
    let info: rusage_info_v6

    init(_ pid: pid_t) {
        var info = rusage_info_v6()
        let status = withUnsafeMutablePointer(to: &info) {
            $0.withMemoryRebound(to: rusage_info_t?.self, capacity: 1) { proc_pid_rusage(pid, RUSAGE_INFO_V6, $0) }
        }
        guard status == 0 else {
            fputs("Can't read process \(pid): \(String(cString: strerror(errno)))\n", stderr)
            exit(1)
        }
        self.info = info
    }
}

let arguments = CommandLine.arguments.dropFirst().compactMap(Int.init)
guard let pid = arguments.first.map(pid_t.init) else {
    fputs("cost <pid> [seconds] [runs]\n", stderr)
    exit(64)
}
let seconds = arguments.dropFirst().first ?? 10
let runs = arguments.dropFirst(2).first ?? 3

// The kernel counts processor time in Mach ticks, which aren't nanoseconds on Apple silicon.
var base = mach_timebase_info_data_t()
mach_timebase_info(&base)

func column(_ value: Double, _ digits: Int = 1) -> String {
    let text = String(format: "%.\(digits)f", value)
    return String(repeating: " ", count: max(0, 12 - text.count)) + text
}

print("     CPU %    M instr/s   on P-cores %     mW    wakeups/s     MB")
for _ in 0..<runs {
    let a = Reading(pid)
    sleep(UInt32(seconds))
    let b = Reading(pid)
    let elapsed = Double(b.time - a.time) / 1e9
    let ticks = Double(b.info.ri_user_time + b.info.ri_system_time - a.info.ri_user_time - a.info.ri_system_time)
    let instructions = Double(b.info.ri_instructions - a.info.ri_instructions)
    let performance = Double(b.info.ri_pinstructions - a.info.ri_pinstructions)
    let wakeups = Double(b.info.ri_interrupt_wkups + b.info.ri_pkg_idle_wkups - a.info.ri_interrupt_wkups - a.info.ri_pkg_idle_wkups)
    print(
        column(ticks * Double(base.numer) / Double(base.denom) / 1e9 / elapsed * 100),
        column(instructions / 1e6 / elapsed),
        column(instructions > 0 ? performance / instructions * 100 : 0, 0),
        column(Double(b.info.ri_energy_nj - a.info.ri_energy_nj) / 1e6 / elapsed),
        column(wakeups / elapsed),
        column(Double(b.info.ri_phys_footprint) / 1_048_576))
}
