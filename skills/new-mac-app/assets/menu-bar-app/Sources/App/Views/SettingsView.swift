import Sprue
import SwiftUI

struct SettingsView: View {
    static let size = CGSize(width: 480, height: 220)

    @Bindable var model: AppModel

    var body: some View {
        SettingCard {
            LoginItem()
            SettingRow(title: "On") {
                SettingSwitch(title: "On", isOn: $model.isOn)
            }
        }
        .padding(.horizontal, 40)
        .padding(.top, 60)
        .frame(maxHeight: .infinity, alignment: .top)
    }
}
