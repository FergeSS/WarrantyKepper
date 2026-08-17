import SwiftUI
import Photos
import WebKit

struct ProductDetailView: View {
    @EnvironmentObject private var router: AppRouter
    @EnvironmentObject private var language: LanguageStore
    @EnvironmentObject private var store: ItemStore
    @ObservedObject var item: Item
    @State private var selectedDocument: Data?
    @State private var confirmDelete = false
    @State private var message: String?

    private var documents: [Data] {
        guard let archived = item.photoDocuments as? Data else { return [] }
        return (try? NSKeyedUnarchiver.unarchivedObject(ofClasses: [NSArray.self, NSData.self], from: archived) as? [Data]) ?? []
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 0) {
                ItemImage(data: item.photoItem).frame(width: 325, height: 145).clipShape(RoundedRectangle(cornerRadius: 16))
                categoryBadge

                Text(item.title ?? "").font(.ysabeau(.black, size: 18)).foregroundStyle(.black).lineLimit(2)
                    .frame(height: 50, alignment: .leading)

                infoPanel

                HStack {
                    Text(language.text("documents_title")).font(.ysabeau(.semiBold, size: 16))
                    Spacer()
                    downloadAllButton
                }.padding(.top, 20)

                LazyVGrid(columns: Array(repeating: GridItem(.fixed(96), spacing: 10), count: 3), spacing: 10) {
                    ForEach(Array(documents.enumerated()), id: \.offset) { _, data in
                        Button { selectedDocument = data } label: {
                            ItemImage(data: data).frame(width: 96, height: 68).clipShape(RoundedRectangle(cornerRadius: 15))
                        }.buttonStyle(.plain)
                    }
                }.frame(minHeight: 160, alignment: .top).padding(.top, 15)

                actionButtons
            }
            .padding(12.5)
            .frame(width: 350)
            .frame(minHeight: 698, alignment: .top)
            .background(.white, in: RoundedRectangle(cornerRadius: 21))
            .overlay(RoundedRectangle(cornerRadius: 21).stroke(Palette.peach))
            .padding(.vertical, 10)
        }
        .background(Palette.canvas)
        .onAppear { router.title = "Products" }
        .fullScreenCover(isPresented: Binding(get: { selectedDocument != nil }, set: { if !$0 { selectedDocument = nil } })) {
            ZStack(alignment: .topTrailing) {
                Color.black.ignoresSafeArea()
                if let selectedDocument { ItemImage(data: selectedDocument).scaledToFit().padding() }
                Button { selectedDocument = nil } label: {
                    Image(systemName: "xmark.circle.fill").font(.system(size: 32)).foregroundStyle(.white).padding()
                }
            }
        }
        .confirmationDialog(language.text("delete_product"), isPresented: $confirmDelete, titleVisibility: .visible) {
            Button(language.text("delete"), role: .destructive) { store.delete(item); router.back() }
            Button(language.text("cancel"), role: .cancel) {}
        } message: { Text(language.text("confirm_delete_product")) }
        .alert(language.text("done"), isPresented: Binding(get: { message != nil }, set: { if !$0 { message = nil } })) {
            Button("OK", role: .cancel) {}
        } message: { Text(message ?? "") }
    }

    private func infoRow(icon: String, title: String?, value: String) -> some View {
        HStack(spacing: 5) {
            Image(icon).resizable().scaledToFit().frame(width: 16, height: 16)
            if let title { Text(language.text(title)).font(.ysabeau(.semiBold, size: 12)) }
            Text(value).font(.ysabeau(.semiBold, size: 12)).lineLimit(1)
            Spacer()
        }.foregroundStyle(Palette.secondary).frame(height: 35)
    }

    private var categoryBadge: some View {
        HStack(spacing: 8) {
            Image(categoryImageName)
                .resizable()
                .scaledToFit()
                .frame(width: 26, height: 26)
            Text(categoryTitle)
                .font(.ysabeau(.semiBold, size: 11))
                .foregroundStyle(.black)
                .lineLimit(2)
        }
        .padding(.horizontal, 8)
        .frame(width: 139, height: 35)
        .background(downloadGradient, in: RoundedRectangle(cornerRadius: 15))
        .padding(.top, 15)
    }

    private var categoryTitle: String {
        CategoryCatalog.title(Int(item.category), language: language)
    }

    private var infoPanel: some View {
        VStack(alignment: .leading, spacing: 0) {
            infoRow(icon: "shop", title: "purchase_date", value: (item.dateBuy ?? Date()).displayDate())
            infoRow(icon: "privacy", title: "warranty", value: warrantyDescription)
            infoRow(icon: "fix", title: nil, value: repairDescription)
        }
        .padding(.horizontal, 10)
        .frame(height: 105)
        .background(Palette.menu, in: RoundedRectangle(cornerRadius: 15))
    }

    private var downloadAllButton: some View {
        Button(action: saveAllDocuments) {
            HStack(spacing: 5) {
                Text(language.text("download_all"))
                    .font(.ysabeau(.semiBold, size: 14))
                Image("icon-arrow-download")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 8, height: 9)
            }
            .foregroundStyle(.black)
            .frame(width: 115, height: 27)
            .background(downloadGradient, in: Capsule())
        }
        .buttonStyle(.plain)
    }

    private var actionButtons: some View {
        HStack(spacing: 10) {
            Button { confirmDelete = true } label: {
                Text(language.text("delete"))
                    .font(.ysabeau(.semiBold, size: 16))
                    .foregroundStyle(.black)
                    .frame(width: 97, height: 40)
                    .background(Palette.gray, in: RoundedRectangle(cornerRadius: 15))
            }
            Spacer()
            Button {
                router.push(.edit(item.objectID))
                router.title = "Edit Product"
            } label: {
                HStack(spacing: 8) {
                    Image("icon-edit").resizable().scaledToFit().frame(width: 16, height: 16)
                    Text(language.text("edit"))
                }
                .font(.ysabeau(.semiBold, size: 16))
                .foregroundStyle(.black)
                .frame(width: 169, height: 40)
                .background(Palette.gray, in: RoundedRectangle(cornerRadius: 15))
            }
        }
        .buttonStyle(.plain)
    }

    private var downloadGradient: LinearGradient {
        LinearGradient(colors: [Palette.gradientTop, Palette.gradientBottom], startPoint: .leading, endPoint: .trailing)
    }

    private var warrantyDescription: String {
        let months = Int(item.durationWarranty / 30)
        let key: String
        let lastTwo = months % 100, last = months % 10
        if 11...19 ~= lastTwo { key = "months_11_19" }
        else if last == 1 { key = "month_1" }
        else if 2...4 ~= last { key = "months_2_4" }
        else { key = "months_5_10" }
        let end = (item.dateBuy ?? Date()).addingWarranty(days: item.durationWarranty)
        return "\(months) \(language.text(key)) (\(language.text("until")) \(end.displayDate()))"
    }

    private var categoryImageName: String {
        let index = Int(item.category) + 2
        return "icon-category-big-black-\(index)"
    }

    private var repairDescription: String {
        guard item.isRepair, let start = item.startRepair, let end = item.endRepair else { return language.text("no_repairs") }
        return "\(language.text("was_repair_from")) \(start.displayDate()) \(language.text("to")) \(end.displayDate())"
    }

    private func saveAllDocuments() {
        let values = documents
        guard !values.isEmpty else { message = language.text("no_documents_to_save"); return }
        PHPhotoLibrary.requestAuthorization(for: .addOnly) { status in
            guard status == .authorized || status == .limited else {
                Task { @MainActor in message = language.text("please_grant_access") }; return
            }
            PHPhotoLibrary.shared().performChanges {
                for data in values where UIImage(data: data) != nil {
                    PHAssetCreationRequest.forAsset().addResource(with: .photo, data: data, options: nil)
                }
            } completionHandler: { success, _ in
                Task { @MainActor in message = language.text(success ? "successfully_saved" : "failed_save_all_documents") }
            }
        }
    }
}

struct PolicyView: View {
    @EnvironmentObject private var router: AppRouter
    var body: some View {
        WebView(resource: "terms", extension: "html")
            .background(Color.white)
            .onAppear { router.title = "Privacy Policy" }
    }
}

private struct WebView: UIViewRepresentable {
    let resource: String
    let `extension`: String
    func makeUIView(context: Context) -> WKWebView {
        let view = WKWebView()
        if let url = Bundle.main.url(forResource: resource, withExtension: `extension`) {
            view.loadFileURL(url, allowingReadAccessTo: url.deletingLastPathComponent())
        }
        return view
    }
    func updateUIView(_ uiView: WKWebView, context: Context) {}
}
