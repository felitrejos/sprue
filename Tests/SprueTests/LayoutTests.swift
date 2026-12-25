import Sprue
import SwiftUI
import Testing

@MainActor
struct LayoutTests {
    private let long = Array(repeating: "Nobody thought about how much room there is for this.", count: 12).joined(separator: " ")

    @Test func aRowKeepsItsMarginsAroundATitleOfManyLines() {
        let title = "One\nTwo\nThree\nFour"
        #expect(size(of: SettingRow(title: title) {}, in: 300).height == size(of: Text(title).font(.system(size: 13)), in: 300).height + 18)
        #expect(size(of: SettingRow(title: "One") {}, in: 300).height == 41)
    }

    @Test func aLongValueStaysInItsRow() {
        let row = SettingRow(title: "Value") { SettingValue(text: long) }
        #expect(size(of: row, in: 300) == CGSize(width: 300, height: 41))
    }

    @Test(arguments: [("Radio couldn\u{2019}t update", 9), (Array(repeating: "Radio couldn\u{2019}t update", count: 4).joined(separator: " "), 4)])
    func theUpdateWindowFitsAnyMessage(title: String, sentences: Int) {
        let step = UpdateStep.message(title: title, detail: String(long.prefix(54 * sentences))) {}
        let view = UpdateView(app: "Radio", status: UpdateStatus(step: step, version: "2.0"), notesURL: { _ in URL(filePath: "/") }) {}
        #expect(step.size == CGSize(width: 440, height: 364))
        #expect(NSHostingController(rootView: view).sizeThatFits(in: step.size).height <= step.size.height)
    }

    @Test(arguments: [("\u{1B}", 53, false), ("\r", 36, true)])
    func escapeIsLaterAndReturnIsUpdate(key: String, code: UInt16, installs: Bool) async throws {
        var replies: [Bool] = []
        let step = UpdateStep.found(version: "2.1", notes: []) { replies.append($0) }
        let window = GlassWindow(size: step.size, content: UpdateView(app: "Radio", status: UpdateStatus(step: step, version: "2.0"), notesURL: { _ in URL(filePath: "/") }) {})
        window.orderFront(nil)
        defer { window.close() }
        try await Task.sleep(for: .milliseconds(100))
        let press = try #require(NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: window.windowNumber, context: nil, characters: key, charactersIgnoringModifiers: key, isARepeat: false, keyCode: code))
        #expect(window.performKeyEquivalent(with: press))
        #expect(replies == [installs])
    }

    private func size(of view: some View, in width: CGFloat) -> CGSize {
        NSHostingController(rootView: view).sizeThatFits(in: CGSize(width: width, height: 1000))
    }
}
