import SwiftUI

struct MainView: View {
    @EnvironmentObject private var router: AppRouter
    @EnvironmentObject private var language: LanguageStore
    @EnvironmentObject private var store: ItemStore

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .bottomTrailing) {
                LinearGradient(colors: [Palette.gradientTop, Palette.gradientBottom], startPoint: .top, endPoint: .bottom)

                VStack(spacing: 0) {
                    topActions
                        .frame(height: 60)
                    ScrollView(showsIndicators: false) {
                        VStack(spacing: 20) {
                            allProducts
                            LazyVGrid(columns: Array(repeating: GridItem(.fixed(110), spacing: 10), count: 3), spacing: 16) {
                                ForEach(0..<6, id: \.self) { categoryCard($0) }
                            }
                        }
                        .frame(width: 350)
                        .padding(.bottom, 97)
                    }
                    .offset(y: -4)
                }

                addButton
                    .padding(.trailing, 20)
                    .padding(.bottom, 20)
            }
        }
        .onAppear {
            router.title = "Warranty Keeper"
            store.reload()
        }
    }

    private var topActions: some View {
        HStack {
            Button { NotificationCenter.default.post(name: .showWarrantyAlert, object: nil) } label: {
                ZStack {
                    Image("bells").resizable().frame(width: 100, height: 41)
                    Text("\(store.expiring.count)")
                        .font(.ysabeau(.black, size: 16)).foregroundStyle(.white)
                        .frame(width: 40, height: 30)
                        .offset(x: 10, y: -5.5)
                }
                .frame(width: 100, height: 41)
            }
            .offset(y: -10)
            Spacer()
            Button { router.push(.search); router.title = "Search" } label: {
                Image("search_button").resizable().frame(width: 55, height: 45)
            }
        }
        .padding(.horizontal, 20)
    }

    private var allProducts: some View {
        Button { router.push(.products(0)); router.title = "Products" } label: {
            HStack(spacing: 10) {
                Circle().fill(.white).frame(width: 44, height: 44)
                    .overlay(Image("icon-category-big-black-1").resizable().scaledToFit().frame(width: 24, height: 24))
                Text(language.text("All products"))
                    .font(.ysabeau(.semiBold, size: 14)).foregroundStyle(.black)
                Spacer()
                HStack(spacing: 4) {
                    Text(language.text("Total:")).font(.ysabeau(.semiBold, size: 10))
                    Text("\(store.items.count)").font(.ysabeau(.semiBold, size: 16))
                }
                .foregroundStyle(.black)
                .frame(width: 101, height: 35)
                .background(.white, in: Capsule())
            }
            .padding(.leading, 33)
            .padding(.trailing, 16)
            .frame(width: 350, height: 64)
            .background(Palette.card, in: RoundedRectangle(cornerRadius: 15))
        }
        .buttonStyle(.plain)
    }

    private func categoryCard(_ index: Int) -> some View {
        let values = store.inCategory(index)
        return Button {
            router.push(.products(index + 1)); router.title = "Products"
        } label: {
            VStack(spacing: 0) {
                Circle().fill(.white).frame(width: 44, height: 44)
                    .overlay(Image("icon-category-big-black-\(index + 2)").resizable().scaledToFit().frame(width: 24, height: 24))
                    .padding(.top, 15)
                Text(CategoryCatalog.title(index, language: language))
                    .font(.ysabeau(.semiBold, size: 14))
                    .foregroundStyle(.black)
                    .multilineTextAlignment(.center)
                    .lineLimit(3)
                    .frame(height: 63)
                    .padding(.horizontal, 5)
                    .padding(.top, 5)
                Spacer(minLength: 0)
                ZStack(alignment: .bottom) {
                    Color.white
                    VStack(spacing: 1) {
                        HStack(spacing: 5) {
                            ForEach(Array(values.prefix(4).enumerated()), id: \.offset) { _, item in
                                ItemImage(data: item.photoItem).frame(width: 20, height: 20).clipShape(RoundedRectangle(cornerRadius: 5))
                            }
                        }
                        Text("\(language.text("Items")): \(values.count)")
                            .font(.ysabeau(.semiBold, size: 10)).foregroundStyle(.black)
                    }
                    .padding(.bottom, 3)
                }
                .frame(height: 60)
            }
            .frame(width: 110, height: 187)
            .background(Palette.card)
            .clipShape(RoundedRectangle(cornerRadius: 15))
        }
        .buttonStyle(.plain)
    }

    private var addButton: some View {
        Button { router.push(.add); router.title = "add_product_nav_title" } label: {
            HStack(spacing: 14) {
                Image("arrow").resizable().scaledToFit().frame(width: 16, height: 16)
                Text(language.text("Add Product")).font(.system(size: 14)).foregroundStyle(.white)
            }
            .frame(width: 171, height: 57)
            .background(Palette.red, in: RoundedRectangle(cornerRadius: 21))
        }
        .buttonStyle(.plain)
    }
}

struct ItemImage: View {
    let data: Data?
    var body: some View {
        if let data, let image = UIImage(data: data) {
            Image(uiImage: image).resizable().scaledToFill()
        } else {
            Image("empty").resizable().scaledToFill()
        }
    }
}
