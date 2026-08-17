import SwiftUI
import CoreData

struct AppShell: View {
    @EnvironmentObject private var router: AppRouter
    @EnvironmentObject private var language: LanguageStore
    @EnvironmentObject private var store: ItemStore
    @State private var menuVisible = false
    @State private var warrantyVisible = false

    var body: some View {
        ZStack(alignment: .trailing) {
            VStack(spacing: 0) {
                AppHeader(menuVisible: $menuVisible)
                NavigationStack(path: $router.path) {
                    tabContent
                        .navigationDestination(for: AppRoute.self) { route in
                            destination(route)
                                .navigationBarBackButtonHidden(true)
                                .toolbar(.hidden, for: .navigationBar)
                        }
                }
                .toolbar(.hidden, for: .navigationBar)
                AppTabBar()
            }
            .background(Palette.canvas)

            if menuVisible {
                Color.black.opacity(0.5)
                    .ignoresSafeArea()
                    .onTapGesture { withAnimation(.easeOut(duration: 0.3)) { menuVisible = false } }
                    .transition(.opacity)
                SideMenu(isVisible: $menuVisible)
                    .transition(.move(edge: .trailing))
            }

            if warrantyVisible {
                WarrantyAlert(isPresented: $warrantyVisible)
                    .transition(.opacity)
                    .zIndex(3)
            }
        }
        .environment(\.locale, Locale(identifier: language.code))
        .onReceive(NotificationCenter.default.publisher(for: .showWarrantyAlert)) { _ in
            warrantyVisible = true
        }
        .animation(.easeOut(duration: 0.3), value: menuVisible)
    }

    @ViewBuilder
    private var tabContent: some View {
        switch router.selectedTab {
        case 1: HistoryView()
        case 2: ArticlesView()
        default: MainView()
        }
    }

    @ViewBuilder
    private func destination(_ route: AppRoute) -> some View {
        switch route {
        case .products(let category): ProductsView(initialCategory: category)
        case .search: SearchView()
        case .add: ProductFormView(item: nil)
        case .detail(let id):
            if let item = store.item(with: id) { ProductDetailView(item: item) }
            else { EmptyView() }
        case .edit(let id):
            if let item = store.item(with: id) { ProductFormView(item: item) }
            else { EmptyView() }
        case .policy: PolicyView()
        }
    }
}

private struct AppHeader: View {
    @EnvironmentObject private var router: AppRouter
    @EnvironmentObject private var language: LanguageStore
    @Binding var menuVisible: Bool

    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                Text(language.text(router.title))
                    .font(.ysabeau(.black, size: 16))
                    .foregroundStyle(.black)
                    .lineLimit(1)

                HStack {
                    if !router.path.isEmpty {
                        Button(action: router.back) {
                            Image("icon-back")
                                .resizable()
                                .scaledToFit()
                                .frame(width: 28, height: 28)
                        }
                        .accessibilityLabel(language.text("cancel"))
                    }
                    Spacer()
                    Button {
                        withAnimation { menuVisible = true }
                    } label: {
                        Image("icon-menu")
                            .resizable()
                            .scaledToFit()
                            .frame(width: 31, height: 31)
                    }
                    .accessibilityLabel(language.text("Menu"))
                }
                .padding(.horizontal, 16)
            }
            .frame(height: 44)
        }
        .background(Color.white)
        .overlay(alignment: .bottom) { Rectangle().fill(Palette.peach).frame(height: 1) }
        .zIndex(2)
    }
}

private struct AppTabBar: View {
    @EnvironmentObject private var router: AppRouter
    @EnvironmentObject private var language: LanguageStore

    var body: some View {
        HStack {
            tab(0, title: "Items", image: "items", selected: "items_sel")
            tab(1, title: "History", image: "history", selected: "history_sel")
            tab(2, title: "Advises", image: "article", selected: "article_sel")
        }
        .frame(height: 79)
        .background(Color.white)
    }

    private func tab(_ index: Int, title: String, image: String, selected: String) -> some View {
        Button {
            router.home(tab: index)
            router.title = index == 0 ? "Warranty Keeper" : index == 1 ? "History" : "Useful Tips"
        } label: {
            VStack(spacing: 6) {
                ZStack {
                    if router.selectedTab == index && index == 0 {
                        Circle().fill(Palette.peach).frame(width: 40, height: 40)
                    }
                    Image(router.selectedTab == index ? selected : image)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 25, height: 25)
                }
                .frame(height: 40)
                Text(language.text(title))
                    .font(.ysabeau(.semiBold, size: 11))
                    .foregroundStyle(router.selectedTab == index ? Color.black : Color.gray)
            }
            .frame(maxWidth: .infinity)
            .offset(y: 4)
        }
        .buttonStyle(.plain)
    }
}

private struct SideMenu: View {
    @EnvironmentObject private var router: AppRouter
    @EnvironmentObject private var language: LanguageStore
    @Binding var isVisible: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text(language.text("Menu"))
                    .font(.ysabeau(.black, size: 20))
                Spacer()
                Button { withAnimation { isVisible = false } } label: {
                    Image("close-menu").resizable().scaledToFit().frame(width: 30, height: 30)
                }
            }
            .frame(height: 40)
            .padding(.bottom, 20)

            menuItem(icon: "items", title: "Items", subtitle: nil) { selectTab(0) }
            menuItem(icon: "history", title: "History", subtitle: "HistorySubtitle") { selectTab(1) }
            menuItem(icon: "search", title: "Search", subtitle: "SearchSubtitle") {
                router.path.removeAll(); router.push(.search); router.title = "Search"; close()
            }
            menuItem(icon: "article", title: "Advises", subtitle: "AdvisesSubtitle") { selectTab(2) }
            menuItem(icon: "policy", title: "PrivacyPolicy", subtitle: nil) {
                router.path.removeAll(); router.push(.policy); router.title = "Privacy Policy"; close()
            }

            Text(language.text("SelectLanguage"))
                .font(.ysabeau(.black, size: 16))
                .padding(.top, 15)
                .padding(.bottom, 10)

            HStack(spacing: 10) {
                languageButton("RU", code: "ru")
                languageButton("EN", code: "en")
            }
            Spacer()
        }
        .padding(.top, 40)
        .padding(.horizontal, 20)
        .frame(width: 315)
        .background(Palette.menu)
        .ignoresSafeArea()
    }

    private func menuItem(icon: String, title: String, subtitle: String?, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(alignment: .top, spacing: 10) {
                Image(icon).resizable().scaledToFit().frame(width: 24, height: 24)
                VStack(alignment: .leading, spacing: 0) {
                    Text(language.text(title)).font(.ysabeau(.black, size: 16)).foregroundStyle(.black)
                    if let subtitle {
                        Text(language.text(subtitle)).font(.ysabeau(.semiBold, size: 14)).foregroundStyle(Palette.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                Spacer()
            }
            .frame(minHeight: subtitle == nil ? 40 : 60, alignment: .top)
        }
        .buttonStyle(.plain)
    }

    private func languageButton(_ title: String, code: String) -> some View {
        Button { language.set(code) } label: {
            Text(title).font(.ysabeau(.black, size: 16)).foregroundStyle(.black)
                .frame(width: 90, height: 40)
                .background(Image(language.code == code ? "selected" : "no-selected").resizable())
        }
        .buttonStyle(.plain)
    }

    private func selectTab(_ index: Int) {
        router.home(tab: index)
        router.title = index == 0 ? "Warranty Keeper" : index == 1 ? "History" : "Useful Tips"
        close()
    }

    private func close() { withAnimation { isVisible = false } }
}

extension Notification.Name {
    static let showWarrantyAlert = Notification.Name("ShowWarrantyAlert")
}
