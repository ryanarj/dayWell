import DaywellCore
import SwiftUI

struct PrepareView: View {
    @Bindable var viewModel: PrepareViewModel
    var appViewModel: DaywellAppViewModel? = nil
    @State private var showingNewChecklistSheet = false
    @State private var showingHelpersSheet = false
    @State private var newTitle = ""
    @State private var newSummary = ""
    @State private var checklistPendingDelete: ChecklistSnapshot?
    @State private var deepLinkedChecklistID: UUID?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: DWSpacing.xl) {
                if viewModel.checklists.isEmpty {
                    EmptyState(
                        symbolName: DWAppTab.prepare.systemImage,
                        title: DWAppTab.prepare.emptyTitle,
                        message: DWAppTab.prepare.emptyMessage,
                        actionTitle: "New checklist",
                        action: {
                            newTitle = ""
                            newSummary = ""
                            showingNewChecklistSheet = true
                        }
                    )
                }

                starterTemplatesSection

                if !viewModel.checklists.isEmpty {
                    yourChecklistsSection
                }

                if let errorMessage = viewModel.errorMessage {
                    Text(errorMessage)
                        .font(.dwCaption)
                        .foregroundStyle(Color.dwInkSoft)
                }
            }
            .padding(DWSpacing.screenMargin)
        }
        .background(Color.dwCanvas.ignoresSafeArea())
        .navigationTitle(DWAppTab.prepare.title)
        .toolbar {
            if appViewModel != nil {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        showingHelpersSheet = true
                    } label: {
                        Label("My Helpers", systemImage: "hands.sparkles")
                    }
                    .accessibilityLabel("My Helpers")
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    newTitle = ""
                    newSummary = ""
                    showingNewChecklistSheet = true
                } label: {
                    Label("New checklist", systemImage: "plus")
                }
                .accessibilityLabel("New checklist")
            }
        }
        .sheet(isPresented: $showingHelpersSheet) {
            if let appViewModel {
                HelpersSheetView(viewModel: appViewModel)
            }
        }
        .sheet(isPresented: $showingNewChecklistSheet) {
            newChecklistSheet
        }
        .alert(
            "Remove this checklist?",
            isPresented: Binding(
                get: { checklistPendingDelete != nil },
                set: { if !$0 { checklistPendingDelete = nil } }
            ),
            presenting: checklistPendingDelete
        ) { target in
            Button("Remove", role: .destructive) {
                viewModel.deleteChecklist(id: target.id)
                checklistPendingDelete = nil
            }
            Button("Keep", role: .cancel) {
                checklistPendingDelete = nil
            }
        } message: { _ in
            Text("Remove this checklist? You can't undo this.")
        }
        .onAppear {
            viewModel.reloadIfNeeded()
            consumePendingRouteIfNeeded()
        }
        .onChange(of: appViewModel?.pendingRoute) { _, _ in
            consumePendingRouteIfNeeded()
        }
        .navigationDestination(item: $deepLinkedChecklistID) { checklistID in
            ChecklistDetailView(
                checklistID: checklistID,
                viewModel: viewModel
            )
        }
    }

    private func consumePendingRouteIfNeeded() {
        guard let appViewModel else { return }
        if case .checklist(let id) = appViewModel.pendingRoute {
            viewModel.reload()
            if viewModel.checklist(id: id) != nil {
                deepLinkedChecklistID = id
            }
            appViewModel.clearPendingRoute()
        }
    }

    private var starterTemplatesSection: some View {
        DWCard(
            title: "Starter templates",
            subtitle: "Add a starting list you can edit any way you like."
        ) {
            VStack(alignment: .leading, spacing: DWSpacing.sm) {
                ForEach(ChecklistTemplateKind.allCases) { template in
                    HStack(alignment: .center, spacing: DWSpacing.sm) {
                        VStack(alignment: .leading, spacing: DWSpacing.xxs) {
                            Text(template.displayTitle)
                                .font(.dwHeadline)
                                .foregroundStyle(Color.dwInk)
                                .fixedSize(horizontal: false, vertical: true)
                            Text(template.defaultSummary)
                                .font(.dwCaption)
                                .foregroundStyle(Color.dwInkSoft)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer(minLength: DWSpacing.xs)
                        Button {
                            viewModel.addStarterTemplate(template)
                        } label: {
                            HStack(spacing: DWSpacing.xxs) {
                                Image(systemName: "plus.circle.fill")
                                    .symbolRenderingMode(.hierarchical)
                                Text("Add")
                                    .font(.dwHeadline)
                            }
                            .padding(.horizontal, DWSpacing.sm)
                            .padding(.vertical, DWSpacing.xs)
                            .frame(minWidth: 44, minHeight: 44)
                            .foregroundStyle(Color.dwSageDeep)
                            .background(
                                Color.dwSurfaceMuted,
                                in: RoundedRectangle(cornerRadius: DWRadius.control, style: .continuous)
                            )
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Add starter template \(template.displayTitle)")
                    }
                    if template != ChecklistTemplateKind.allCases.last {
                        Divider()
                            .overlay(Color.dwHairline)
                    }
                }
            }
        }
    }

    private var yourChecklistsSection: some View {
        VStack(alignment: .leading, spacing: DWSpacing.md) {
            Text("Your checklists")
                .font(.dwTitle)
                .foregroundStyle(Color.dwInk)

            ForEach(viewModel.checklists) { checklist in
                DWCard {
                    VStack(alignment: .leading, spacing: DWSpacing.sm) {
                        NavigationLink {
                            ChecklistDetailView(
                                checklistID: checklist.id,
                                viewModel: viewModel
                            )
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: DWSpacing.xxs) {
                                    Text(checklist.title)
                                        .font(.dwHeadline)
                                        .foregroundStyle(Color.dwInk)
                                    if let summary = checklist.summary {
                                        Text(summary)
                                            .font(.dwCaption)
                                            .foregroundStyle(Color.dwInkSoft)
                                    }
                                    Text(progressText(for: checklist))
                                        .font(.dwCaption)
                                        .foregroundStyle(Color.dwInkSoft)
                                }
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.dwCaption)
                                    .foregroundStyle(Color.dwInkSoft)
                            }
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Open checklist \(checklist.title)")

                        HStack {
                            if let linkedDay = checklist.linkedDay {
                                Text("Linked to \(linkedDay.relativeOrMediumLabel(relativeTo: viewModel.today))")
                                    .font(.dwCaption)
                                    .foregroundStyle(Color.dwSageDeep)
                            }
                            Spacer()
                            Button {
                                checklistPendingDelete = checklist
                            } label: {
                                Text("Remove")
                                    .font(.dwCaption)
                                    .foregroundStyle(Color.dwInkSoft)
                                    .padding(.vertical, DWSpacing.xxs)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("Remove checklist \(checklist.title)")
                        }
                    }
                }
            }
        }
    }

    private func progressText(for checklist: ChecklistSnapshot) -> String {
        let total = checklist.items.count
        let checked = checklist.activeRun?.checkedItemIDs.count ?? 0
        if checked > 0 {
            return "\(checked) of \(total) checked"
        }
        return "\(total) items"
    }

    private var newChecklistSheet: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: DWSpacing.md) {
                    DWCard(title: "Checklist details") {
                        VStack(alignment: .leading, spacing: DWSpacing.sm) {
                            TextField("Title", text: $newTitle)
                                .font(.dwBody)
                                .padding(DWSpacing.sm)
                                .background(
                                    Color.dwSurfaceMuted,
                                    in: RoundedRectangle(cornerRadius: DWRadius.control, style: .continuous)
                                )
                                .accessibilityLabel("Checklist title field")

                            TextField("Optional short note", text: $newSummary)
                                .font(.dwBody)
                                .padding(DWSpacing.sm)
                                .background(
                                    Color.dwSurfaceMuted,
                                    in: RoundedRectangle(cornerRadius: DWRadius.control, style: .continuous)
                                )
                                .accessibilityLabel("Checklist summary field")
                        }
                    }

                    if let errorMessage = viewModel.errorMessage {
                        Text(errorMessage)
                            .font(.dwCaption)
                            .foregroundStyle(Color.dwInkSoft)
                    }
                }
                .padding(DWSpacing.screenMargin)
            }
            .background(Color.dwCanvas.ignoresSafeArea())
            .navigationTitle("New checklist")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        showingNewChecklistSheet = false
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        if viewModel.createChecklist(title: newTitle, summary: newSummary) {
                            showingNewChecklistSheet = false
                        }
                    }
                    .disabled(newTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    .accessibilityLabel("Save checklist")
                }
            }
        }
    }
}

struct ChecklistDetailView: View {
    let checklistID: UUID
    @Bindable var viewModel: PrepareViewModel

    @State private var newItemTitle = ""
    @State private var showingRenameSheet = false
    @State private var renameTitle = ""
    @State private var renameSummary = ""
    @State private var editingItem: ChecklistItemSnapshot?
    @State private var editingItemTitle = ""

    private var checklist: ChecklistSnapshot? {
        viewModel.checklist(id: checklistID)
    }

    var body: some View {
        ScrollView {
            if let checklist {
                let checkedSet = Set(checklist.activeRun?.checkedItemIDs ?? [])
                VStack(alignment: .leading, spacing: DWSpacing.xl) {
                    DWCard(
                        title: checklist.title,
                        subtitle: checklist.summary
                    ) {
                        VStack(alignment: .leading, spacing: DWSpacing.sm) {
                            HStack {
                                Text("\(checkedSet.count) of \(checklist.items.count) checked")
                                    .font(.dwHeadline)
                                    .foregroundStyle(Color.dwInk)
                                Spacer()
                                DWButton("Reset", style: .secondary) {
                                    viewModel.resetChecklistRun(for: checklist.id)
                                }
                                .accessibilityLabel("Reset checklist")
                            }

                            Divider().overlay(Color.dwHairline)

                            HStack(spacing: DWSpacing.sm) {
                                if checklist.linkedDay == viewModel.today {
                                    Text("Linked to Today")
                                        .font(.dwCaption)
                                        .foregroundStyle(Color.dwSageDeep)
                                    Spacer()
                                    DWButton("Unlink", style: .quiet) {
                                        viewModel.linkChecklist(id: checklist.id, toDay: nil, taskID: checklist.linkedTaskID)
                                    }
                                    .accessibilityLabel("Unlink from Today")
                                } else {
                                    DWButton("Link to Today", systemImage: "calendar", style: .secondary) {
                                        viewModel.linkChecklist(
                                            id: checklist.id,
                                            toDay: viewModel.today,
                                            taskID: checklist.linkedTaskID
                                        )
                                    }
                                    .accessibilityLabel("Link to Today")
                                }
                            }

                            if !viewModel.availableTasks.isEmpty {
                                Menu {
                                    Button("None") {
                                        viewModel.linkChecklist(
                                            id: checklist.id,
                                            toDay: checklist.linkedDay,
                                            taskID: nil
                                        )
                                    }
                                    ForEach(viewModel.availableTasks) { task in
                                        Button(task.title) {
                                            viewModel.linkChecklist(
                                                id: checklist.id,
                                                toDay: checklist.linkedDay,
                                                taskID: task.id
                                            )
                                        }
                                    }
                                } label: {
                                    HStack(spacing: DWSpacing.xs) {
                                        Image(systemName: "link")
                                        Text(linkedTaskLabel(for: checklist))
                                            .font(.dwCaption)
                                    }
                                    .foregroundStyle(Color.dwSageDeep)
                                }
                                .accessibilityLabel("Link checklist to task")
                            }
                        }
                    }

                    DWCard(title: "Items") {
                        VStack(alignment: .leading, spacing: DWSpacing.sm) {
                            ForEach(Array(checklist.items.enumerated()), id: \.element.id) { index, item in
                                let isChecked = checkedSet.contains(item.id)
                                HStack(spacing: DWSpacing.sm) {
                                    Button {
                                        viewModel.toggleItem(in: checklist.id, itemID: item.id)
                                    } label: {
                                        HStack(spacing: DWSpacing.sm) {
                                            Image(systemName: isChecked ? "checkmark.circle.fill" : "circle")
                                                .font(.dwHeadline)
                                                .foregroundStyle(isChecked ? Color.dwSageDeep : Color.dwInkSoft)
                                            Text(item.title)
                                                .font(.dwBody)
                                                .foregroundStyle(isChecked ? Color.dwInkSoft : Color.dwInk)
                                                .strikethrough(isChecked)
                                                .multilineTextAlignment(.leading)
                                            Spacer()
                                        }
                                        .frame(minHeight: 44)
                                    }
                                    .buttonStyle(.plain)
                                    .accessibilityLabel("Toggle item \(item.title)")
                                    .accessibilityValue(isChecked ? "Checked" : "Unchecked")

                                    Menu {
                                        Button("Edit item") {
                                            editingItem = item
                                            editingItemTitle = item.title
                                        }
                                        if index > 0 {
                                            Button("Move up") {
                                                viewModel.moveItems(
                                                    in: checklist.id,
                                                    from: IndexSet(integer: index),
                                                    to: index - 1
                                                )
                                            }
                                        }
                                        if index < checklist.items.count - 1 {
                                            Button("Move down") {
                                                viewModel.moveItems(
                                                    in: checklist.id,
                                                    from: IndexSet(integer: index),
                                                    to: index + 2
                                                )
                                            }
                                        }
                                        Button("Remove item", role: .destructive) {
                                            viewModel.deleteItem(id: item.id, in: checklist.id)
                                        }
                                    } label: {
                                        Image(systemName: "ellipsis.circle")
                                            .font(.dwHeadline)
                                            .foregroundStyle(Color.dwInkSoft)
                                            .frame(minWidth: 44, minHeight: 44)
                                    }
                                    .accessibilityLabel("Actions for \(item.title)")
                                }
                                .accessibilityAction(named: "Edit item") {
                                    editingItem = item
                                    editingItemTitle = item.title
                                }
                                .accessibilityAction(named: "Remove item") {
                                    viewModel.deleteItem(id: item.id, in: checklist.id)
                                }

                                if index < checklist.items.count - 1 {
                                    Divider().overlay(Color.dwHairline)
                                }
                            }

                            HStack(spacing: DWSpacing.sm) {
                                TextField("Add an item", text: $newItemTitle)
                                    .font(.dwBody)
                                    .padding(DWSpacing.sm)
                                    .background(
                                        Color.dwSurfaceMuted,
                                        in: RoundedRectangle(cornerRadius: DWRadius.control, style: .continuous)
                                    )
                                    .accessibilityLabel("Add checklist item field")

                                DWButton("Add", style: .secondary) {
                                    if viewModel.addItem(to: checklist.id, title: newItemTitle) {
                                        newItemTitle = ""
                                    }
                                }
                                .disabled(newItemTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                                .accessibilityLabel("Add checklist item")
                            }
                            .padding(.top, DWSpacing.xs)
                        }
                    }
                }
                .padding(DWSpacing.screenMargin)
            }
        }
        .background(Color.dwCanvas.ignoresSafeArea())
        .navigationTitle(checklist?.title ?? "Checklist")
        .toolbar {
            if let checklist {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Rename") {
                        renameTitle = checklist.title
                        renameSummary = checklist.summary ?? ""
                        showingRenameSheet = true
                    }
                    .accessibilityLabel("Rename checklist")
                }
            }
        }
        .sheet(isPresented: $showingRenameSheet) {
            renameChecklistSheet
        }
        .sheet(item: $editingItem) { item in
            editItemSheet(item: item)
        }
    }

    private func linkedTaskLabel(for checklist: ChecklistSnapshot) -> String {
        guard
            let taskID = checklist.linkedTaskID,
            let match = viewModel.availableTasks.first(where: { $0.id == taskID })
        else {
            return "Link to a task"
        }
        return "Linked task: \(match.title)"
    }

    private var renameChecklistSheet: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: DWSpacing.md) {
                    DWCard(title: "Rename checklist") {
                        VStack(alignment: .leading, spacing: DWSpacing.sm) {
                            TextField("Title", text: $renameTitle)
                                .font(.dwBody)
                                .padding(DWSpacing.sm)
                                .background(
                                    Color.dwSurfaceMuted,
                                    in: RoundedRectangle(cornerRadius: DWRadius.control, style: .continuous)
                                )
                                .accessibilityLabel("Rename checklist title field")

                            TextField("Optional short note", text: $renameSummary)
                                .font(.dwBody)
                                .padding(DWSpacing.sm)
                                .background(
                                    Color.dwSurfaceMuted,
                                    in: RoundedRectangle(cornerRadius: DWRadius.control, style: .continuous)
                                )
                                .accessibilityLabel("Rename checklist summary field")
                        }
                    }
                }
                .padding(DWSpacing.screenMargin)
            }
            .background(Color.dwCanvas.ignoresSafeArea())
            .navigationTitle("Rename")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        showingRenameSheet = false
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        if viewModel.renameChecklist(id: checklistID, title: renameTitle, summary: renameSummary) {
                            showingRenameSheet = false
                        }
                    }
                    .disabled(renameTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    .accessibilityLabel("Save renamed checklist")
                }
            }
        }
    }

    private func editItemSheet(item: ChecklistItemSnapshot) -> some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: DWSpacing.md) {
                    DWCard(title: "Edit item") {
                        TextField("Item title", text: $editingItemTitle)
                            .font(.dwBody)
                            .padding(DWSpacing.sm)
                            .background(
                                Color.dwSurfaceMuted,
                                in: RoundedRectangle(cornerRadius: DWRadius.control, style: .continuous)
                            )
                            .accessibilityLabel("Edit checklist item title field")
                    }
                }
                .padding(DWSpacing.screenMargin)
            }
            .background(Color.dwCanvas.ignoresSafeArea())
            .navigationTitle("Edit item")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        editingItem = nil
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        if viewModel.updateItem(id: item.id, title: editingItemTitle) {
                            editingItem = nil
                        }
                    }
                    .disabled(editingItemTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    .accessibilityLabel("Save edited checklist item")
                }
            }
        }
    }
}
