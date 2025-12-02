import SwiftUI

private enum InfoPlistKeys {
    static let version = "CFBundleShortVersionString"
    static let build = "CFBundleVersion"
}

private enum Layout {
    static let textFieldWidth: CGFloat = 80
    static let topPadding: CGFloat = 40
}

struct MaterialTextFieldStyle: TextFieldStyle {
    func _body(configuration: TextField<Self._Label>) -> some View {
        configuration
            .textFieldStyle(.plain)
            .padding(.horizontal, 6)
            .padding(.vertical, 6)
            .background(.thickMaterial)
            .cornerRadius(6)
    }
}

struct SettingsView: View {
    @AppStorage(Constants.UserDefaults.url) private var savedURL: String = ""
    @AppStorage(Constants.UserDefaults.popoverWidth) private var popoverWidth: Double = Constants.Defaults.width
    @AppStorage(Constants.UserDefaults.popoverHeight) private var popoverHeight: Double = Constants.Defaults.height
    @AppStorage(Constants.UserDefaults.refreshOnOpen) private var refreshOnOpen: Bool = false
    @AppStorage(Constants.UserDefaults.hideNavigationBar) private var hideNavigationBar: Bool = false
    @State private var launchAtLogin: Bool = LaunchAtLogin.shared.isEnabled

    private func labelValueRow(label: String, value: String) -> some View {
        HStack(alignment: .center) {
            Text(NSLocalizedString(label, comment: ""))
            Spacer()
            Text(value)
                .foregroundColor(.secondary)
        }
    }

    private func sizeInputRow(label: String, value: Binding<Double>) -> some View {
        HStack(alignment: .center) {
            Text(NSLocalizedString(label, comment: ""))
            Spacer()
            TextField("", value: value, format: .number.precision(.fractionLength(0)))
                .frame(width: Layout.textFieldWidth)
            Text(NSLocalizedString("px", comment: ""))
        }
    }

    var body: some View {
        Form {
            Section(header: Text(NSLocalizedString("Web Page URL", comment: ""))) {
                HStack(alignment: .center, spacing: 12) {
                    Text(NSLocalizedString("URL:", comment: ""))
                    TextField("", text: $savedURL, prompt: Text(NSLocalizedString("https://example.com/...", comment: "")))
                        .help(Text(NSLocalizedString("Enter the URL of any web page you want to display", comment: "")))
                }
            }

            Section(header: Text(NSLocalizedString("Behavior", comment: ""))) {
                Toggle(NSLocalizedString("Launch at login", comment: ""), isOn: $launchAtLogin)
                    .help(Text(NSLocalizedString("Automatically start DCMiniBrowser when you log in", comment: "")))
                    .onChange(of: launchAtLogin) { newValue in
                        LaunchAtLogin.shared.isEnabled = newValue
                    }

                Toggle(NSLocalizedString("Refresh page when opening popover", comment: ""), isOn: $refreshOnOpen)
                    .help(Text(NSLocalizedString("Automatically reload the web page each time you click the menu bar icon", comment: "")))

                Toggle(NSLocalizedString("Hide navigation bar", comment: ""), isOn: $hideNavigationBar)
                    .help(Text(NSLocalizedString("Hide the browser navigation bar to maximize the web view area", comment: "")))
            }

            Section(header: Text(NSLocalizedString("Popover Size", comment: ""))) {
                sizeInputRow(label: "Width:", value: $popoverWidth)
                sizeInputRow(label: "Height:", value: $popoverHeight)

                Text(NSLocalizedString("Changes will take effect the next time you open the popover", comment: ""))
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Section {
                HStack {
                    Spacer()
                    Button(NSLocalizedString("Quit DCMiniBrowser", comment: "")) {
                        NSApplication.shared.terminate(nil)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.red)
                }
            }

            Section(header: Text(NSLocalizedString("About", comment: ""))) {
                labelValueRow(label: "App:", value: "DCMiniBrowser")
                labelValueRow(label: "Version:", value: "\(appVersion) (\(appBuild))")
                labelValueRow(label: "Created by:", value: "David Corbin")
                labelValueRow(label: "License:", value: "MIT License")
            }
        }
        .formStyle(.grouped)
        .scrollContentBackground(.hidden)
        .padding(.top, Layout.topPadding)
        .padding([.leading, .trailing, .bottom])
        .background(.regularMaterial)
    }

    private var appVersion: String {
        Bundle.main.infoDictionary?[InfoPlistKeys.version] as? String ?? "Unknown"
    }

    private var appBuild: String {
        Bundle.main.infoDictionary?[InfoPlistKeys.build] as? String ?? "Unknown"
    }
}

#Preview {
    SettingsView()
}
