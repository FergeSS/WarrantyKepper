import SwiftUI
import CoreData

struct ProductRow: View {
    @EnvironmentObject private var language: LanguageStore
    let item: Item
    var repairMode = false

    var body: some View {
        HStack(spacing: 10) {
            ItemImage(data: item.photoItem)
                .frame(width: repairMode ? 65 : 75, height: repairMode ? 65 : 75)
                .clipShape(RoundedRectangle(cornerRadius: 21))
            VStack(alignment: .leading, spacing: 5) {
                Text(item.title ?? "")
                    .font(.ysabeau(.black, size: 16)).foregroundStyle(Palette.ink)
                    .lineLimit(2)
                    .frame(maxWidth: .infinity, minHeight: 40, alignment: .topLeading)
                if repairMode {
                    HStack(spacing: 5) {
                        Image("fix").resizable().scaledToFit().frame(width: 16, height: 16)
                        Text(repairDate).font(.ysabeau(.semiBold, size: 14)).foregroundStyle(Palette.secondary)
                    }
                } else {
                    HStack(spacing: 5) {
                        Image("shop").resizable().scaledToFit().frame(width: 16, height: 16)
                        Text((item.dateBuy ?? Date()).displayDate())
                            .font(.ysabeau(.semiBold, size: 14)).foregroundStyle(Palette.secondary)
                        Spacer(minLength: 3)
                        Image("privacy").resizable().scaledToFit().frame(width: 16, height: 16)
                        Text(language.text("until ") + warrantyEnd.displayDate())
                            .font(.ysabeau(.semiBold, size: 14)).foregroundStyle(Palette.secondary)
                            .lineLimit(1)
                    }
                }
            }
        }
        .padding(10)
        .frame(width: 350, height: 95)
        .background(.white, in: RoundedRectangle(cornerRadius: 21))
        .overlay(RoundedRectangle(cornerRadius: 21).stroke(Palette.peach, lineWidth: 1))
        .shadow(color: .black.opacity(0.1), radius: 4, y: 4)
    }

    private var warrantyEnd: Date {
        (item.dateBuy ?? Date()).addingWarranty(days: item.durationWarranty)
    }

    private var repairDate: String {
        guard let start = item.startRepair, let end = item.endRepair else { return "с --.--.---- до --.--.----" }
        return language.format("from %@ to %@", start.displayDate(), end.displayDate())
    }
}

struct ProductsView: View {
    @EnvironmentObject private var router: AppRouter
    @EnvironmentObject private var language: LanguageStore
    @EnvironmentObject private var store: ItemStore
    @State private var selectedCategory: Int

    init(initialCategory: Int) { _selectedCategory = State(initialValue: initialCategory) }

    private var filtered: [Item] {
        selectedCategory == 0 ? store.items : store.inCategory(selectedCategory - 1)
    }

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            Palette.canvas.ignoresSafeArea()
            VStack(spacing: 0) {
                VStack(spacing: 0) {
                    WarrantyActions()
                        .frame(height: 80)
                    categoryStrip
                        .frame(height: 47)
                }
                .background(LinearGradient(colors: [Palette.gradientTop, Palette.gradientBottom], startPoint: .top, endPoint: .bottom))

                ScrollView(showsIndicators: false) {
                    LazyVStack(spacing: 10) {
                        if filtered.isEmpty {
                            Text(emptyMessage).font(.ysabeau(.semiBold, size: 10)).foregroundStyle(.gray)
                                .frame(maxWidth: .infinity).padding(.top, 100)
                        }
                        ForEach(filtered, id: \.objectID) { item in
                            Button { router.push(.detail(item.objectID)); router.title = item.title ?? "" } label: {
                                ProductRow(item: item)
                            }.buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 10)
                    .padding(.bottom, 70)
                }
            }
            AddProductButton().padding(10)
        }
        .onAppear { router.title = "Products"; store.reload() }
    }

    private var categoryStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(0..<7, id: \.self) { index in
                    Button { selectedCategory = index } label: {
                        HStack(spacing: 5) {
                            Circle().fill(selectedCategory == index ? Palette.red : .black).frame(width: 16, height: 16)
                                .overlay(Image("list-category-icons-\(index + 1)").resizable().scaledToFit().frame(width: 12, height: 12))
                            Text(index == 0 ? language.text("All products") : CategoryCatalog.title(index - 1, language: language))
                                .font(.ysabeau(.semiBold, size: 9)).foregroundStyle(selectedCategory == index ? Palette.red : .black)
                                .multilineTextAlignment(.leading).lineLimit(2)
                        }
                        .padding(.horizontal, 8)
                        .frame(height: 41)
                        .background(selectedCategory == index ? Color.white : Palette.card, in: Capsule())
                    }.buttonStyle(.plain)
                }
            }.padding(.horizontal, 20)
        }
    }

    private var emptyMessage: String {
        let name = selectedCategory == 0 ? language.text("All products") : CategoryCatalog.title(selectedCategory - 1, language: language)
        return language.format("No items in category \"%@\"", name)
    }
}

struct WarrantyActions: View {
    @EnvironmentObject private var router: AppRouter
    @EnvironmentObject private var store: ItemStore

    var body: some View {
        HStack {
            Button { NotificationCenter.default.post(name: .showWarrantyAlert, object: nil) } label: {
                ZStack {
                    Image("bells").resizable().scaledToFit().frame(width: 100, height: 41)
                    Text("\(store.expiring.count)").font(.ysabeau(.black, size: 16)).foregroundStyle(.white).offset(x: 12, y: -5)
                }
            }
            Spacer()
            Button { router.push(.search); router.title = "Search" } label: {
                Image("search_button").resizable().scaledToFit().frame(width: 55, height: 45)
            }
        }.padding(.horizontal, 20)
    }
}

struct AddProductButton: View {
    @EnvironmentObject private var router: AppRouter
    @EnvironmentObject private var language: LanguageStore

    var body: some View {
        Button { router.push(.add); router.title = "add_product_nav_title" } label: {
            HStack(spacing: 14) {
                Image("arrow").resizable().scaledToFit().frame(width: 16, height: 16)
                Text(language.text("Add Product")).font(.system(size: 14)).foregroundStyle(.white)
            }.frame(width: 171, height: 57).background(Palette.red, in: RoundedRectangle(cornerRadius: 21))
        }.buttonStyle(.plain)
    }
}

struct SearchView: View {
    @EnvironmentObject private var router: AppRouter
    @EnvironmentObject private var language: LanguageStore
    @EnvironmentObject private var store: ItemStore
    @State private var query = ""

    private var results: [Item] {
        query.isEmpty ? store.items : store.items.filter { ($0.title ?? "").localizedCaseInsensitiveContains(query) }
    }

    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                LinearGradient(colors: [Palette.gradientTop, Palette.gradientBottom], startPoint: .top, endPoint: .bottom)
                HStack {
                    Image(systemName: "magnifyingglass").foregroundStyle(Palette.secondary)
                    TextField(language.text("SearchPlaceholder"), text: $query)
                        .font(.ysabeau(.semiBold, size: 16)).foregroundStyle(Palette.secondary)
                }
                .padding(.horizontal, 14)
                .frame(width: 350, height: 45)
                .background(.white, in: Capsule())
            }.frame(height: 60)
            ScrollView {
                LazyVStack(spacing: 10) {
                    ForEach(results, id: \.objectID) { item in
                        Button { router.push(.detail(item.objectID)); router.title = item.title ?? "" } label: { ProductRow(item: item) }
                            .buttonStyle(.plain)
                    }
                }.padding(.vertical, 10)
            }
        }
        .background(Palette.canvas)
        .onAppear { router.title = "Search"; store.reload() }
    }
}

struct HistoryView: View {
    @EnvironmentObject private var router: AppRouter
    @EnvironmentObject private var store: ItemStore

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 15) {
                ForEach(store.repaired, id: \.objectID) { item in ProductRow(item: item, repairMode: true) }
            }.padding(.vertical, 20)
        }
        .background(Palette.canvas)
        .onAppear { router.title = "History"; store.reload() }
    }
}

struct ArticlesView: View {
    @EnvironmentObject private var router: AppRouter
    @EnvironmentObject private var language: LanguageStore
    var body: some View {
        ScrollView(showsIndicators: false) {
            Image("article_\(language.code)").resizable().scaledToFit().frame(width: 390)
        }
        .background(Palette.canvas)
        .onAppear { router.title = "Useful Tips" }
    }
}

struct WarrantyAlert: View {
    @EnvironmentObject private var store: ItemStore
    @EnvironmentObject private var language: LanguageStore
    @EnvironmentObject private var router: AppRouter
    @Binding var isPresented: Bool

    var body: some View {
        ZStack {
            Color.black.opacity(0.55).ignoresSafeArea()
            VStack(spacing: 0) {
                ZStack(alignment: .top) {
                    Image("bells").resizable().scaledToFit().frame(width: 100, height: 41)
                    Text("\(store.expiring.count)").font(.ysabeau(.black, size: 16)).foregroundStyle(.white).padding(.top, 5)
                }
                Text(language.text("ExpiringWarrantyTitle"))
                    .font(.ysabeau(.extraBold, size: 16)).foregroundStyle(Palette.secondary)
                    .multilineTextAlignment(.center).frame(height: 79).padding(.horizontal, 20)
                ScrollView {
                    LazyVStack(spacing: 10) {
                        ForEach(store.expiring, id: \.objectID) { item in
                            Button {
                                isPresented = false; router.push(.detail(item.objectID)); router.title = item.title ?? ""
                            } label: { ProductRow(item: item) }.buttonStyle(.plain)
                        }
                    }
                }.frame(height: 330)
                Button { isPresented = false } label: {
                    Image("ok").resizable().scaledToFit().frame(width: 350, height: 60)
                }.buttonStyle(.plain).padding(.bottom, 20)
            }
            .frame(width: 374, height: 501)
            .background(.white, in: RoundedRectangle(cornerRadius: 21))
            .overlay(RoundedRectangle(cornerRadius: 21).stroke(Palette.peach))
            .clipShape(RoundedRectangle(cornerRadius: 21))
        }
    }
}
