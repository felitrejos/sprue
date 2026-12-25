import Sprue
import SwiftUI

/// What the panel shows.
struct PanelContent: View {
    @Bindable var model: AppModel

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("On")
                Spacer()
                SettingSwitch(title: "On", isOn: $model.isOn)
            }
            .padding(.horizontal, Design.inset)
            .frame(height: Design.rowHeight)
        }
        .padding(Design.inset)
        .glassEffect(.regular, in: .rect(cornerRadius: Design.panelRadius))
    }
}
