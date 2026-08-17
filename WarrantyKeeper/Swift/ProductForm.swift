import SwiftUI
import PhotosUI
import CoreData

struct ProductFormView: View {
    @EnvironmentObject private var router: AppRouter
    @EnvironmentObject private var language: LanguageStore
    @EnvironmentObject private var store: ItemStore
    let item: Item?
    @State private var draft: ProductDraft
    @State private var itemSelection: PhotosPickerItem?
    @State private var documentSelection: [PhotosPickerItem] = []
    @State private var showCategories = false
    @State private var errorMessage: String?

    init(item: Item?) {
        self.item = item
        _draft = State(initialValue: item.map(ProductDraft.init(item:)) ?? ProductDraft())
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            ZStack(alignment: .topLeading) {
                fixedLabel("product_name_label", y: 20, height: 20)
                TextField("", text: $draft.title).formField()
                    .frame(width: 310, height: 40).offset(x: 20, y: 50)

                fixedLabel("warranty_duration_label", y: 100, height: 25)
                TextField("", text: warrantyMonthsBinding)
                    .keyboardType(.numberPad).formField()
                    .frame(width: 152, height: 40).offset(x: 20, y: 130)
                Text(language.text("months_label")).formValue()
                    .frame(width: 148, height: 40).offset(x: 182, y: 130)

                fixedLabel("purchase_date_label", x: 20, y: 180, width: 148, height: 20)
                fixedLabel("warranty_until_label", x: 182, y: 180, width: 148, height: 25)
                FormDateField(date: $draft.purchaseDate)
                    .frame(width: 148, height: 40).offset(x: 20, y: 210)
                HStack(spacing: 6) {
                    Image("privacy").resizable().scaledToFit().frame(width: 16, height: 16)
                    Text(draft.warrantyMonths > 0 ? warrantyEnd.displayDate() : "")
                        .font(.ysabeau(.extraBold, size: 16)).foregroundStyle(Palette.secondary)
                }
                .padding(.leading, 10)
                .frame(width: 148, height: 40, alignment: .leading)
                .background(Palette.card, in: Capsule())
                .offset(x: 182, y: 210)

                fixedLabel("category_label", y: 260, height: 25)
                Button { showCategories = true } label: {
                    Text(CategoryCatalog.title(draft.category, language: language))
                        .font(.ysabeau(.extraBold, size: 16)).foregroundStyle(.black)
                        .frame(width: 310, height: 40)
                        .background(Palette.peach, in: Capsule())
                }
                .buttonStyle(.plain).offset(x: 20, y: 290)

                fixedLabel("item_photo_label", y: 340, height: 20)
                HStack(spacing: 8) {
                    ZStack {
                        PhotosPicker(selection: $itemSelection, matching: .images) {
                            ProductPhotoTile(data: nil)
                        }
                        if let data = draft.itemPhoto {
                            ItemImage(data: data)
                                .frame(width: 96, height: 68)
                                .clipShape(RoundedRectangle(cornerRadius: 20))
                                .allowsHitTesting(false)
                        }
                    }
                    if draft.itemPhoto != nil {
                        Button { draft.itemPhoto = nil; itemSelection = nil } label: {
                            Image("Group 2").resizable().scaledToFit().frame(width: 24, height: 24)
                        }.buttonStyle(.plain)
                    }
                }
                .frame(height: 68).offset(x: 20, y: 370)

                fixedLabel("documents_photo_label", y: 450, height: 20)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(Array(draft.documents.enumerated()), id: \.offset) { index, data in
                            ZStack(alignment: .topLeading) {
                                ProductPhotoTile(data: data)
                                Button { draft.documents.remove(at: index) } label: {
                                    Image("Group 2").resizable().scaledToFit().frame(width: 24, height: 24).padding(5)
                                }.buttonStyle(.plain)
                            }
                        }
                        if draft.documents.count < 20 {
                            PhotosPicker(selection: $documentSelection, maxSelectionCount: 20 - draft.documents.count, matching: .images) {
                                ProductPhotoTile(data: nil)
                            }
                        }
                    }
                }
                .frame(width: 310, height: 80, alignment: .leading).offset(x: 20, y: 480)

                fixedLabel("documents_location_label", y: 560, height: 20)
                TextField("", text: $draft.documentsLocation).formField()
                    .frame(width: 310, height: 40).offset(x: 20, y: 590)

                fixedLabel("repair_question_label", y: 640, height: 25)
                HStack(spacing: 10) {
                    choiceButton("no_button", selected: !draft.isRepair) { draft.isRepair = false }
                    choiceButton("yes_button", selected: draft.isRepair) { draft.isRepair = true }
                }
                .frame(width: 314, height: 40).offset(x: 20, y: 670)

                if draft.isRepair {
                    fixedLabel("repair_date_label", y: 720, height: 20)
                    Text(language.text("repair_from_label"))
                        .font(.ysabeau(.semiBold, size: 12)).foregroundStyle(Palette.secondary)
                        .frame(width: 35, height: 40, alignment: .leading).offset(x: 20, y: 750)
                    FormDateField(date: $draft.repairStart)
                        .frame(width: 120, height: 40).offset(x: 55, y: 750)
                    Text(language.text("repair_to_label"))
                        .font(.ysabeau(.semiBold, size: 12)).foregroundStyle(Palette.secondary)
                        .frame(width: 28, height: 40).offset(x: 182, y: 750)
                    FormDateField(date: $draft.repairEnd)
                        .frame(width: 120, height: 40).offset(x: 210, y: 750)
                }

                fixedLabel("comment_label", y: 800, height: 20)
                TextEditor(text: $draft.comment)
                    .font(.ysabeau(.extraBold, size: 16)).scrollContentBackground(.hidden)
                    .padding(10).frame(width: 310, height: 70)
                    .background(Palette.peach, in: RoundedRectangle(cornerRadius: 20))
                    .offset(x: 20, y: 830)

                formActions
                    .frame(width: 308, height: 40).offset(x: 20, y: 950)
            }
            .frame(width: 350, height: 1006, alignment: .topLeading)
            .background {
                RoundedRectangle(cornerRadius: 21)
                    .fill(.white)
                    .shadow(color: .black.opacity(0.2), radius: 4, y: 4)
            }
            .overlay(RoundedRectangle(cornerRadius: 21).stroke(Palette.peach))
            .padding(.bottom, 10)
            .offset(y: 0)
        }
        .background(Palette.canvas)
        .onAppear { router.title = item == nil ? "add_product_nav_title" : "Edit Product" }
        .onChange(of: itemSelection) { selection in loadItemPhoto(selection) }
        .onChange(of: documentSelection) { selections in loadDocuments(selections) }
        .sheet(isPresented: $showCategories) { CategorySelection(selected: $draft.category) }
        .alert(language.text("Error"), isPresented: Binding(get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } })) {
            Button("OK", role: .cancel) {}
        } message: { Text(errorMessage ?? "") }
    }

    private var warrantyEnd: Date { Calendar.current.date(byAdding: .month, value: draft.warrantyMonths, to: draft.purchaseDate) ?? draft.purchaseDate }

    private var warrantyMonthsBinding: Binding<String> {
        Binding(
            get: { draft.warrantyMonths == 0 ? "" : String(draft.warrantyMonths) },
            set: { draft.warrantyMonths = Int($0.filter(\.isNumber)) ?? 0 }
        )
    }

    private func fixedLabel(_ key: String, x: CGFloat = 20, y: CGFloat, width: CGFloat = 310, height: CGFloat) -> some View {
        Text(language.text(key))
            .font(.ysabeau(.semiBold, size: 16)).foregroundStyle(Palette.secondary)
            .frame(width: width, height: height, alignment: .leading)
            .offset(x: x, y: y)
    }

    private func choiceButton(_ key: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(language.text(key)).font(.ysabeau(.extraBold, size: 16)).foregroundStyle(.black)
                .frame(maxWidth: .infinity, minHeight: 40)
                .background(selected ? Palette.peach : Color.white, in: Capsule())
                .overlay(Capsule().stroke(Palette.peach))
        }.buttonStyle(.plain)
    }

    private var formActions: some View {
        HStack(spacing: 10) {
            Button { router.back() } label: {
                Text(language.text("cancel_button"))
                    .font(.ysabeau(.semiBold, size: 16))
                    .foregroundStyle(.black)
                    .frame(width: 97, height: 40)
                    .background(Palette.gray, in: RoundedRectangle(cornerRadius: 15))
            }
            Button(action: save) {
                Text(language.text("save_button"))
                    .font(.ysabeau(.semiBold, size: 16))
                    .foregroundStyle(.white)
                    .frame(width: 195, height: 40)
                    .background(Palette.red, in: RoundedRectangle(cornerRadius: 15))
            }
        }
        .buttonStyle(.plain)
    }

    private func loadItemPhoto(_ selection: PhotosPickerItem?) {
        guard let selection else { return }
        Task { if let data = try? await selection.loadTransferable(type: Data.self) { await MainActor.run { draft.itemPhoto = data } } }
    }

    private func loadDocuments(_ selections: [PhotosPickerItem]) {
        Task {
            var loaded: [Data] = []
            for selection in selections {
                if let data = try? await selection.loadTransferable(type: Data.self) { loaded.append(data) }
            }
            await MainActor.run { draft.documents.append(contentsOf: loaded); documentSelection = [] }
        }
    }

    private func save() {
        guard !draft.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            errorMessage = language.text("Enter product name"); return
        }
        guard draft.warrantyMonths > 0 else { errorMessage = language.text("Specify warranty period"); return }
        guard !draft.isRepair || draft.repairStart <= draft.repairEnd else {
            errorMessage = language.text("Repair start date cannot be later than end date"); return
        }
        store.save(draft: draft, editing: item)
        router.back()
    }
}

private struct ProductPhotoTile: View {
    let data: Data?
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 20).fill(Palette.peach)
            if let data { ItemImage(data: data).clipShape(RoundedRectangle(cornerRadius: 20)) }
            else { Text("+").font(.system(size: 24)).foregroundStyle(Palette.secondary) }
        }
        .frame(width: 96, height: 68)
    }
}

private struct FormDateField: View {
    @Binding var date: Date

    var body: some View {
        ZStack {
            Text(date.displayDate())
                .font(.ysabeau(.extraBold, size: 16))
                .foregroundStyle(.black)
                .frame(maxWidth: .infinity, minHeight: 40)
                .background(Palette.peach, in: Capsule())
            DatePicker("", selection: $date, displayedComponents: .date)
                .labelsHidden()
                .datePickerStyle(.compact)
                .opacity(0.02)
                .frame(maxWidth: .infinity, minHeight: 40)
        }
    }
}

private struct CategorySelection: View {
    @EnvironmentObject private var language: LanguageStore
    @Environment(\.dismiss) private var dismiss
    @Binding var selected: Int

    var body: some View {
        ZStack {
            Color.black.opacity(0.55).ignoresSafeArea()
            VStack(spacing: 10) {
                Text(language.text("Product categories"))
                    .font(.ysabeau(.extraBold, size: 16)).foregroundStyle(Palette.secondary).frame(height: 40)
                ForEach(0..<6, id: \.self) { index in
                    Button {
                        selected = index; dismiss()
                    } label: {
                        HStack(spacing: 8) {
                            Circle().fill(.white).frame(width: 32, height: 32)
                                .overlay(Image("icon-category-big-black-\(index + 2)").resizable().scaledToFit().frame(width: 24, height: 24))
                            Text(CategoryCatalog.title(index, language: language)).font(.ysabeau(.semiBold, size: 12)).foregroundStyle(.black)
                            Spacer()
                        }
                        .padding(.horizontal, 8).frame(width: 232, height: 40)
                        .background(selected == index ? AnyShapeStyle(LinearGradient(colors: [Palette.gradientBottom, Palette.gradientTop], startPoint: .leading, endPoint: .trailing)) : AnyShapeStyle(Palette.gray), in: RoundedRectangle(cornerRadius: 15))
                    }.buttonStyle(.plain)
                }
            }
            .padding(20).frame(width: 272, height: 384)
            .background(.white, in: RoundedRectangle(cornerRadius: 21))
            .overlay(RoundedRectangle(cornerRadius: 21).stroke(Palette.peach))
        }
    }
}

private extension View {
    func formField() -> some View {
        self.font(.ysabeau(.extraBold, size: 16)).foregroundStyle(.black)
            .padding(.horizontal, 10).frame(maxWidth: .infinity, minHeight: 40)
            .background(Palette.peach, in: Capsule())
    }

    func formDisabledValue() -> some View {
        self.padding(.horizontal, 8).frame(maxWidth: .infinity, minHeight: 40).background(Palette.card, in: Capsule())
    }

    func formValue() -> some View {
        self.font(.ysabeau(.extraBold, size: 16)).foregroundStyle(.black)
            .frame(maxWidth: .infinity, minHeight: 40).background(Palette.peach, in: Capsule())
    }

}
