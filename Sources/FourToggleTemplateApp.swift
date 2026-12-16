import SwiftUI

@main
public struct FourToggleTemplateApp: App {
    @StateObject private var viewModel = ToggleBoardViewModel()

    public init() {}

    public var body: some Scene {
        WindowGroup {
            ToggleBoardView(viewModel: viewModel)
        }
    }
}
