import MacKit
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
        let view = UpdateView(app: "Radio", status: UpdateStatus(step: step), notesURL: { _ in URL(filePath: "/") }) {}
        #expect(step.size == CGSize(width: 440, height: 364))
        #expect(NSHostingController(rootView: view).sizeThatFits(in: step.size).height <= step.size.height)
    }

    private func size(of view: some View, in width: CGFloat) -> CGSize {
        NSHostingController(rootView: view).sizeThatFits(in: CGSize(width: width, height: 1000))
    }
}
