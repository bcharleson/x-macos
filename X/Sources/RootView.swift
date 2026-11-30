import SwiftUI

struct RootView: View {
    @ObservedObject private var model = AppModel.shared
    @StateObject private var web = WebController()
    @AppStorage("x.useSiteSidebar") private var useSiteSidebar = false
    @State private var searchText = ""

    var body: some View {
        NavigationSplitView {
            SidebarView(selection: selection)
                .navigationSplitViewColumnWidth(min: 180, ideal: 212, max: 260)
        } detail: {
            ZStack(alignment: .top) {
                XWebView(
                    controller: web,
                    request: model.request,
                    hidesSiteSidebar: !useSiteSidebar,
                    onMoneyPrompt: { model.moneyNeedsSafari = $0 }
                )
                if web.isLoading {
                    ProgressView()
                        .controlSize(.small)
                        .padding(8)
                        .frame(maxWidth: .infinity, alignment: .center)
                }
                if model.moneyNeedsSafari {
                    MoneyBanner(
                        onContinue: { model.continueMoneyInSafari() },
                        onDismiss: { model.moneyNeedsSafari = false }
                    )
                    .padding(12)
                }
            }
            .navigationTitle(model.destination.title)
            .toolbar { toolbar }
        }
        .frame(minWidth: 920, minHeight: 620)
        .searchable(text: $searchText, prompt: "Search X")
        .onSubmit(of: .search) { model.search(searchText) }
        .sheet(isPresented: migrationPresented) {
            MigrationView { model.dismissMigration() }
        }
    }

    private var migrationPresented: Binding<Bool> {
        Binding(
            get: { model.showMigration },
            set: { isPresented in
                if !isPresented { model.dismissMigration() }
            }
        )
    }

    private var selection: Binding<Destination> {
        Binding(
            get: { model.destination.showsInSidebar ? model.destination : .home },
            set: { model.open($0) }
        )
    }

    @ToolbarContentBuilder
    private var toolbar: some ToolbarContent {
        ToolbarItemGroup(placement: .navigation) {
            Button { web.goBack() } label: { Image(systemName: "chevron.left") }
                .disabled(!web.canGoBack)
                .help("Back")
            Button { web.goForward() } label: { Image(systemName: "chevron.right") }
                .disabled(!web.canGoForward)
                .help("Forward")
            Button { web.reload() } label: { Image(systemName: "arrow.clockwise") }
                .keyboardShortcut("r", modifiers: .command)
                .help("Reload")
        }
        ToolbarItem(placement: .primaryAction) {
            Button { model.compose() } label: {
                Label("Post", systemImage: "square.and.pencil")
            }
            .keyboardShortcut("n", modifiers: [.command, .shift])
            .help("New post")
        }
    }
}

private struct SidebarView: View {
    @Binding var selection: Destination

    var body: some View {
        VStack(spacing: 0) {
            List(Destination.allCases.filter(\.showsInSidebar), selection: $selection) { destination in
                Label(destination.title, systemImage: destination.symbol)
                    .tag(destination)
            }
            .listStyle(.sidebar)
            Button {
                AppModel.shared.compose()
            } label: {
                Text("Post")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .padding(12)
        }
    }
}

private struct MoneyBanner: View {
    var onContinue: () -> Void
    var onDismiss: () -> Void

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Image(systemName: "touchid")
            VStack(alignment: .leading, spacing: 2) {
                Text("X Money needs a passkey")
                    .font(.headline)
                Text("Touch ID runs in Safari. Come back here when it finishes.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 8)
            Button("Not Now", action: onDismiss)
            Button("Continue in Safari", action: onContinue)
                .keyboardShortcut(.defaultAction)
        }
        .padding(14)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(.separator))
    }
}

private struct MigrationView: View {
    var onContinue: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Grok for Mac is now X")
                .font(.title2.weight(.semibold))
            Text("This update replaces the app you installed. Your X login in this window stays on this Mac. Grok lives in the official Grok app. Check for Updates still uses the same update channel.")
                .fixedSize(horizontal: false, vertical: true)
            Text("Finder may still show the file as Grok.app. The Dock name is X. This app is not affiliated with X Corp. or xAI.")
                .font(.callout)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            HStack {
                Spacer()
                Button("Continue", action: onContinue)
                    .keyboardShortcut(.defaultAction)
            }
        }
        .padding(24)
        .frame(width: 480)
    }
}
