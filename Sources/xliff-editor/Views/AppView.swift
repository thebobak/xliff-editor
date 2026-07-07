import SwiftUI
import UniformTypeIdentifiers

struct AppView: View {
    @StateObject private var viewModel = XLIFFEditorViewModel()
    
    var body: some View {
        NavigationSplitView {
            SidebarView(viewModel: viewModel)
                .navigationSplitViewColumnWidth(min: 220, ideal: 240, max: 300)
        } content: {
            ListView(viewModel: viewModel)
                .navigationSplitViewColumnWidth(min: 400, ideal: 500)
        } detail: {
            if let selectedId = viewModel.selectedUnitId {
                DetailView(viewModel: viewModel, unitId: selectedId)
            } else {
                VStack {
                    Spacer()
                    Image(systemName: "square.and.pencil.gradient.linear")
                        .font(.system(size: 48))
                        .foregroundColor(.secondary.opacity(0.5))
                    Text("Select a segment to edit")
                        .font(.headline)
                        .foregroundColor(.secondary)
                    Spacer()
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color(NSColor.windowBackgroundColor))
            }
        }
        .navigationTitle(viewModel.document?.fileURL?.lastPathComponent ?? "XLIFF Editor")
        .toolbar {
            ToolbarItemGroup(placement: .primaryAction) {
                Button(action: openFile) {
                    Label("Open", systemImage: "folder")
                }
                .keyboardShortcut("o", modifiers: .command)
                .help("Open an XLIFF translation file (⌘O)")
                
                Button(action: { viewModel.saveDocument() }) {
                    Label("Save", systemImage: "square.and.arrow.down")
                }
                .disabled(viewModel.document == nil || !viewModel.hasUnsavedChanges)
                .keyboardShortcut("s", modifiers: .command)
                .help("Save current changes (⌘S)")
                
                Button(action: saveFileAs) {
                    Label("Save As", systemImage: "square.and.arrow.down.on.square")
                }
                .disabled(viewModel.document == nil)
                .keyboardShortcut("s", modifiers: [.command, .shift])
                .help("Save translation to a new file (⇧⌘S)")
            }
        }
    }
    
    private func openFile() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.allowedContentTypes = [
            UTType(filenameExtension: "xliff") ?? .xml,
            UTType(filenameExtension: "xlf") ?? .xml,
            .xml
        ]
        
        if panel.runModal() == .OK, let url = panel.url {
            viewModel.loadFile(from: url)
        }
    }
    
    private func saveFileAs() {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [
            UTType(filenameExtension: "xliff") ?? .xml,
            UTType(filenameExtension: "xlf") ?? .xml,
            .xml
        ]
        panel.nameFieldStringValue = viewModel.document?.fileURL?.lastPathComponent ?? "translated.xliff"
        
        if panel.runModal() == .OK, let url = panel.url {
            viewModel.saveDocument(to: url)
        }
    }
}
