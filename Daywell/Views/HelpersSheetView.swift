import DaywellCore
import SwiftUI

struct HelpersSheetView: View {
    @Environment(\.dismiss) private var dismiss
    let viewModel: DaywellAppViewModel

    @State private var showingEditor = false
    @State private var editingRequest: HelperRequestSnapshot?
    @State private var selectedForShare: Set<UUID> = []
    @State private var isDoneExpanded = false

    private var sections: HelperRequestSections {
        viewModel.helperSections
    }

    private var shareMessage: String? {
        viewModel.formatHelperShareMessage(selectedIDs: selectedForShare)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: DWSpacing.lg) {
                    if sections.isEmpty {
                        EmptyState(
                            symbolName: "hands.sparkles",
                            title: "Practical ways others can help.",
                            message: "Keep a list of small favors — meals, rides, errands — and share a friendly note whenever you'd like.",
                            actionTitle: "Add a helper request",
                            action: {
                                editingRequest = nil
                                showingEditor = true
                            }
                        )
                    } else {
                        if let shareMessage {
                            DWCard(
                                title: "Ready to share",
                                subtitle: "Nothing is sent until you choose who to share with."
                            ) {
                                VStack(alignment: .leading, spacing: DWSpacing.sm) {
                                    Text(shareMessage)
                                        .font(.dwBody)
                                        .foregroundStyle(Color.dwInk)
                                        .padding(DWSpacing.sm)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .background(
                                            Color.dwSurfaceMuted,
                                            in: RoundedRectangle(cornerRadius: DWRadius.control, style: .continuous)
                                        )

                                    ShareLink(item: shareMessage) {
                                        HStack {
                                            Image(systemName: "square.and.arrow.up")
                                            Text("Share selected requests")
                                                .font(.dwHeadline)
                                        }
                                        .frame(maxWidth: .infinity, minHeight: 44)
                                        .foregroundStyle(Color.dwSurface)
                                        .background(
                                            Color.dwSageDeep,
                                            in: RoundedRectangle(cornerRadius: DWRadius.control, style: .continuous)
                                        )
                                    }
                                    .buttonStyle(.plain)
                                    .accessibilityLabel("Share helper requests")
                                }
                            }
                        }

                        if !sections.open.isEmpty {
                            DWCard(
                                title: "Open requests",
                                subtitle: "Tap the share circle to include a request in a message."
                            ) {
                                VStack(alignment: .leading, spacing: DWSpacing.md) {
                                    ForEach(sections.open) { request in
                                        helperRequestRow(request: request)
                                        if request.id != sections.open.last?.id {
                                            Divider().overlay(Color.dwHairline)
                                        }
                                    }
                                }
                            }
                        }

                        if !sections.done.isEmpty {
                            DisclosureGroup(
                                isExpanded: $isDoneExpanded,
                                content: {
                                    VStack(spacing: DWSpacing.sm) {
                                        ForEach(sections.done) { request in
                                            helperRequestRow(request: request)
                                        }
                                    }
                                    .padding(.top, DWSpacing.xs)
                                },
                                label: {
                                    Text("Done (\(sections.done.count))")
                                        .font(.dwHeadline)
                                        .foregroundStyle(Color.dwInkSoft)
                                }
                            )
                        }
                    }
                }
                .padding(DWSpacing.screenMargin)
            }
            .background(Color.dwCanvas.ignoresSafeArea())
            .navigationTitle("My Helpers")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Done") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        editingRequest = nil
                        showingEditor = true
                    } label: {
                        Label("New helper request", systemImage: "plus")
                    }
                    .accessibilityLabel("New helper request")
                }
            }
            .sheet(isPresented: $showingEditor) {
                HelperRequestEditorSheet(
                    viewModel: viewModel,
                    existingRequest: editingRequest
                )
            }
        }
    }

    private func helperRequestRow(request: HelperRequestSnapshot) -> some View {
        let isSelectedForShare = selectedForShare.contains(request.id)
        return HStack(alignment: .top, spacing: DWSpacing.sm) {
            Button {
                viewModel.toggleHelperRequestDone(id: request.id, isDone: request.isDone)
                if !request.isDone {
                    selectedForShare.remove(request.id)
                }
            } label: {
                Image(systemName: request.isDone ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 22))
                    .foregroundStyle(request.isDone ? Color.dwSageDeep : Color.dwInkSoft)
                    .frame(minWidth: 44, minHeight: 44)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(
                request.isDone
                    ? "Mark request \(request.title) undone"
                    : "Mark request \(request.title) done"
            )

            Button {
                editingRequest = request
                showingEditor = true
            } label: {
                VStack(alignment: .leading, spacing: DWSpacing.xxs) {
                    Text(request.title)
                        .font(.dwHeadline)
                        .foregroundStyle(request.isDone ? Color.dwInkSoft : Color.dwInk)
                        .strikethrough(request.isDone)

                    HStack(spacing: DWSpacing.xxs) {
                        Image(systemName: request.category.systemImage)
                        Text(request.category.displayTitle)
                    }
                    .font(.dwCaption)
                    .foregroundStyle(Color.dwSageDeep)

                    if let details = request.details, !details.isEmpty {
                        Text(details)
                            .font(.dwCaption)
                            .foregroundStyle(Color.dwInkSoft)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Edit helper request \(request.title)")

            if !request.isDone {
                Button {
                    if isSelectedForShare {
                        selectedForShare.remove(request.id)
                    } else {
                        selectedForShare.insert(request.id)
                    }
                } label: {
                    HStack(spacing: DWSpacing.xxs) {
                        Image(
                            systemName: isSelectedForShare
                                ? "checkmark.square.fill"
                                : "square"
                        )
                        Text("Share")
                            .font(.dwCaption)
                    }
                    .padding(.horizontal, DWSpacing.xs)
                    .padding(.vertical, DWSpacing.xxs)
                    .frame(minHeight: 36)
                    .foregroundStyle(isSelectedForShare ? Color.dwSageDeep : Color.dwInkSoft)
                    .background(
                        Color.dwSurfaceMuted,
                        in: Capsule()
                    )
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Select \(request.title) to share")
                .accessibilityAddTraits(isSelectedForShare ? .isSelected : [])
            }
        }
    }
}

struct HelperRequestEditorSheet: View {
    @Environment(\.dismiss) private var dismiss
    let viewModel: DaywellAppViewModel
    let existingRequest: HelperRequestSnapshot?

    @State private var title: String
    @State private var category: HelperCategory
    @State private var details: String
    @State private var showingRemoveConfirmation = false

    init(
        viewModel: DaywellAppViewModel,
        existingRequest: HelperRequestSnapshot? = nil
    ) {
        self.viewModel = viewModel
        self.existingRequest = existingRequest
        _title = State(initialValue: existingRequest?.title ?? "")
        _category = State(initialValue: existingRequest?.category ?? .meals)
        _details = State(initialValue: existingRequest?.details ?? "")
    }

    private var isTitleValid: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: DWSpacing.lg) {
                    DWCard(title: existingRequest == nil ? "New helper request" : "Edit helper request") {
                        VStack(alignment: .leading, spacing: DWSpacing.md) {
                            VStack(alignment: .leading, spacing: DWSpacing.xs) {
                                Text("What would help?")
                                    .font(.dwCaption)
                                    .foregroundStyle(Color.dwInkSoft)

                                TextField("e.g. Drop off soup on Wednesday", text: $title)
                                    .font(.dwBody)
                                    .padding(DWSpacing.sm)
                                    .background(
                                        Color.dwSurfaceMuted,
                                        in: RoundedRectangle(cornerRadius: DWRadius.control, style: .continuous)
                                    )
                                    .accessibilityLabel("Helper request title field")
                            }

                            VStack(alignment: .leading, spacing: DWSpacing.xs) {
                                Text("Category")
                                    .font(.dwCaption)
                                    .foregroundStyle(Color.dwInkSoft)

                                LazyVGrid(
                                    columns: [GridItem(.flexible()), GridItem(.flexible())],
                                    spacing: DWSpacing.xs
                                ) {
                                    ForEach(HelperCategory.allCases) { item in
                                        let selected = category == item
                                        Button {
                                            category = item
                                        } label: {
                                            HStack(spacing: DWSpacing.xs) {
                                                Image(systemName: item.systemImage)
                                                Text(item.displayTitle)
                                                    .font(.dwCaption)
                                                    .fontWeight(selected ? .semibold : .regular)
                                            }
                                            .foregroundStyle(Color.dwInk)
                                            .frame(maxWidth: .infinity, minHeight: 44)
                                            .background(
                                                selected ? Color.dwSage.opacity(0.25) : Color.dwSurfaceMuted,
                                                in: RoundedRectangle(cornerRadius: DWRadius.control, style: .continuous)
                                            )
                                            .overlay(
                                                RoundedRectangle(cornerRadius: DWRadius.control, style: .continuous)
                                                    .stroke(selected ? Color.dwSageDeep : Color.dwHairline, lineWidth: 1)
                                            )
                                        }
                                        .buttonStyle(.plain)
                                        .accessibilityLabel("Helper category \(item.displayTitle)")
                                        .accessibilityAddTraits(selected ? .isSelected : [])
                                    }
                                }
                            }

                            VStack(alignment: .leading, spacing: DWSpacing.xs) {
                                Text("Helpful details (optional)")
                                    .font(.dwCaption)
                                    .foregroundStyle(Color.dwInkSoft)

                                TextField("Any timing or preferences", text: $details)
                                    .font(.dwBody)
                                    .padding(DWSpacing.sm)
                                    .background(
                                        Color.dwSurfaceMuted,
                                        in: RoundedRectangle(cornerRadius: DWRadius.control, style: .continuous)
                                    )
                                    .accessibilityLabel("Helper request details field")
                            }

                            Button {
                                if viewModel.saveHelperRequest(
                                    editingID: existingRequest?.id,
                                    title: title,
                                    category: category,
                                    details: details
                                ) {
                                    dismiss()
                                }
                            } label: {
                                Text("Save request")
                                    .font(.dwHeadline)
                                    .frame(maxWidth: .infinity, minHeight: 44)
                                    .foregroundStyle(Color.dwSurface)
                                    .background(
                                        isTitleValid ? Color.dwSageDeep : Color.dwInkSoft.opacity(0.4),
                                        in: RoundedRectangle(cornerRadius: DWRadius.control, style: .continuous)
                                    )
                            }
                            .buttonStyle(.plain)
                            .disabled(!isTitleValid)
                            .accessibilityLabel("Save helper request")

                            if existingRequest != nil {
                                Button(role: .destructive) {
                                    showingRemoveConfirmation = true
                                } label: {
                                    Text("Remove")
                                        .font(.dwHeadline)
                                        .foregroundStyle(Color.dwClay)
                                        .frame(maxWidth: .infinity, minHeight: 44)
                                }
                                .buttonStyle(.plain)
                                .accessibilityLabel("Remove helper request button")
                            }
                        }
                    }
                }
                .padding(DWSpacing.screenMargin)
            }
            .background(Color.dwCanvas.ignoresSafeArea())
            .navigationTitle(existingRequest == nil ? "Add Request" : "Edit Request")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
            .alert(
                HelperService.deleteConfirmationMessage,
                isPresented: $showingRemoveConfirmation
            ) {
                Button("Remove", role: .destructive) {
                    if let existingRequest {
                        viewModel.deleteHelperRequest(id: existingRequest.id)
                    }
                    dismiss()
                }
                .accessibilityLabel("Confirm remove helper request")

                Button("Cancel", role: .cancel) {}
            }
        }
    }
}
