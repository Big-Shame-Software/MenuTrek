import MenuTrekKit
import SwiftUI

/// The palette: a search field over the front app's menu commands. Working UI, so system styles only (bss-brand).
struct PaletteView: View {
    @ObservedObject var model: PaletteModel
    @FocusState private var searchFocused: Bool

    var body: some View {
        VStack(spacing: 0) {
            searchBar
            Divider()
            content
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            if let problem = model.problem {
                Divider()
                Label(problem, systemImage: "exclamationmark.triangle")
                    .font(.callout)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .accessibilityAddTraits(.updatesFrequently)
            }
        }
        .frame(minWidth: 640, maxWidth: .infinity, minHeight: 420, maxHeight: .infinity)
        .background(.regularMaterial)
        .ignoresSafeArea()
        .onAppear { searchFocused = true }
        .onChange(of: model.openCount) { searchFocused = true }
    }

    private var searchBar: some View {
        HStack(spacing: 10) {
            if let icon = model.targetIcon {
                Image(nsImage: icon)
                    .resizable()
                    .frame(width: 22, height: 22)
                    .accessibilityHidden(true)
            }
            TextField("Search \(model.targetName)’s menus", text: $model.query)
                .textFieldStyle(.plain)
                .font(.title3)
                .focused($searchFocused)
                .accessibilityLabel("Search the menus of \(model.targetName)")
                .onSubmit { model.runSelected() }
                .onKeyPress(.upArrow) { model.move(-1); return .handled }
                .onKeyPress(.downArrow) { model.move(1); return .handled }
                .onKeyPress(.pageUp) { model.move(-8); return .handled }
                .onKeyPress(.pageDown) { model.move(8); return .handled }
                .onKeyPress(.escape) { model.dismiss(); return .handled }
        }
        .padding(.horizontal, 14)
        .padding(.top, 16)
        .padding(.bottom, 14)
    }

    @ViewBuilder private var content: some View {
        switch model.state {
        case .loading:
            message(symbol: "filemenu.and.selection", "Reading \(model.targetName)’s menus…")
        case .needsPermission:
            VStack(spacing: 12) {
                message(symbol: "lock.shield", "MenuTrek needs Accessibility access to read and use other apps’ menus.")
                Button("Open Accessibility Settings") {
                    model.dismiss()
                    AppController.shared.openAccessibilitySettings()
                }
            }
        case .ownApp:
            message(symbol: "filemenu.and.selection", "Switch to another app first. MenuTrek searches the menus of the app in front.")
        case .failed(let text):
            message(symbol: "exclamationmark.triangle", text)
        case .ready:
            if model.results.isEmpty {
                message(symbol: "magnifyingglass", model.query.isEmpty
                        ? "\(model.targetName) has no menu commands MenuTrek can see."
                        : "No menu command matches “\(model.query)”.")
            } else {
                list
            }
        }
    }

    private var list: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(Array(model.results.enumerated()), id: \.element.id) { index, command in
                        CommandRow(command: command, selected: index == model.selection, statesKnown: model.statesKnown)
                            .id(command.id)
                            .contentShape(Rectangle())
                            .onTapGesture {
                                model.selection = index
                                model.runSelected()
                            }
                    }
                }
                .padding(.vertical, 4)
            }
            .onChange(of: model.selection) {
                if model.results.indices.contains(model.selection) {
                    proxy.scrollTo(model.results[model.selection].id)
                }
            }
            .onChange(of: model.query) {
                if let first = model.results.first { proxy.scrollTo(first.id, anchor: .top) }
            }
        }
    }

    private func message(symbol: String, _ text: String) -> some View {
        VStack(spacing: 10) {
            Image(systemName: symbol)
                .font(.largeTitle)
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            Text(text)
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
                .frame(maxWidth: 420)
        }
        .padding()
    }
}

/// One command: checkmark, title, menu path, availability and shortcut.
struct CommandRow: View {
    let command: MenuCommand
    let selected: Bool
    /// False when the read was made while the palette was open: then neither checkmarks nor "Unavailable" are shown.
    var statesKnown = true

    private var checked: Bool { statesKnown && command.isChecked }
    private var unavailable: Bool { statesKnown && !command.isEnabled }

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "checkmark")
                .font(.caption.weight(.semibold))
                .frame(width: 14)
                .opacity(checked ? 1 : 0)
            VStack(alignment: .leading, spacing: 1) {
                Text(command.title)
                    .lineLimit(1)
                if !command.detailText.isEmpty {
                    Text(command.detailText)
                        .font(.caption)
                        .lineLimit(1)
                        .foregroundStyle(selected ? AnyShapeStyle(.primary.opacity(0.8)) : AnyShapeStyle(.secondary))
                }
            }
            Spacer(minLength: 12)
            if unavailable {
                Text("Unavailable")
                    .font(.caption)
                    .foregroundStyle(selected ? AnyShapeStyle(.primary.opacity(0.8)) : AnyShapeStyle(.secondary))
            }
            if !command.shortcut.isEmpty {
                Text(command.shortcut)
                    .font(.system(.body, design: .default).monospacedDigit())
                    .foregroundStyle(selected ? AnyShapeStyle(.primary.opacity(0.8)) : AnyShapeStyle(.secondary))
            }
        }
        .foregroundStyle(selected ? Color(nsColor: .alternateSelectedControlTextColor) : (unavailable ? .secondary : .primary))
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background {
            if selected {
                RoundedRectangle(cornerRadius: 6).fill(Color(nsColor: .selectedContentBackgroundColor))
            }
        }
        .padding(.horizontal, 6)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
        .accessibilityAddTraits(selected ? [.isButton, .isSelected] : .isButton)
    }

    private var accessibilityText: String {
        var parts = [command.title]
        if !command.path.isEmpty { parts.append("in \(command.pathText)") }
        if let hint = command.hint { parts.append(hint) }
        if !command.shortcut.isEmpty { parts.append(command.shortcut) }
        if checked { parts.append("checked") }
        if unavailable { parts.append("unavailable") }
        return parts.joined(separator: ", ")
    }
}
