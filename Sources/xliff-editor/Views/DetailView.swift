import SwiftUI

struct DetailView: View {
    @ObservedObject var viewModel: XLIFFEditorViewModel
    let unitId: String
    
    @State private var targetText: String = ""
    @State private var stateSelection: String = ""
    
    var body: some View {
        if let unit = viewModel.units.first(where: { $0.id == unitId }) {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // ID & Info Header
                    HStack {
                        Text("Segment: \(unit.id)")
                            .font(.system(.subheadline, design: .monospaced))
                            .foregroundColor(.secondary)
                        Spacer()
                    }
                    
                    // Source Text Box
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Source String")
                                .font(.headline)
                            Spacer()
                            Button(action: {
                                let pasteboard = NSPasteboard.general
                                pasteboard.clearContents()
                                pasteboard.setString(unit.source, forType: .string)
                            }) {
                                Label("Copy", systemImage: "doc.on.doc")
                            }
                            .buttonStyle(.borderless)
                            .controlSize(.small)
                            .help("Copy source string to clipboard")
                        }
                        
                        TokenTextView(text: .constant(unit.source), isEditable: false, tagStyle: viewModel.tagStyle, tagColor: viewModel.tagColor)
                            .frame(minHeight: 80, maxHeight: 150)
                            .background(Color(NSColor.textBackgroundColor))
                            .cornerRadius(8)
                            .overlay(
                                RoundedRectangle(cornerRadius: 8)
                                    .stroke(Color.gray.opacity(0.15), lineWidth: 1)
                            )
                    }
                    
                    // Editable Target Text Box
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Target Translation")
                                .font(.headline)
                            Spacer()
                            Button(action: {
                                // Copy source to target as a helpful helper
                                targetText = unit.source
                            }) {
                                Label("Copy Source", systemImage: "arrow.down.doc")
                            }
                            .buttonStyle(.borderless)
                            .controlSize(.small)
                            .help("Copy source string to target translation")
                        }
                        
                        ZStack(alignment: .topLeading) {
                            if targetText.isEmpty {
                                Text("Enter target translation here...")
                                    .foregroundColor(.secondary.opacity(0.6))
                                    .font(.system(.body, design: .monospaced))
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 12)
                                    .allowsHitTesting(false)
                            }
                            
                            TokenTextView(text: $targetText, isEditable: true, tagStyle: viewModel.tagStyle, tagColor: viewModel.tagColor)
                                .help("Enter target translation here")
                        }
                        .frame(minHeight: 120, maxHeight: 250)
                        .background(Color(NSColor.textBackgroundColor))
                        .cornerRadius(8)
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(Color.gray.opacity(0.2), lineWidth: 1)
                        )
                        .onChange(of: targetText) {
                            handleLocalUpdate()
                        }
                    }
                    
                    // Status Picker
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Translation Status")
                            .font(.headline)
                        
                        Picker("", selection: $stateSelection) {
                            Text("Untranslated / Default").tag("")
                            ForEach(XLIFFState.allCases) { item in
                                Text(item.displayName).tag(item.rawValue)
                            }
                        }
                        .pickerStyle(.segmented)
                        .help("Set translation status (e.g. Needs Translation, Final, Signed Off)")
                        .onChange(of: stateSelection) {
                            handleLocalUpdate()
                        }
                    }
                    .padding(.top, 4)
                    
                    // Notes Section (if available)
                    if !unit.note.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Developer / Context Notes")
                                .font(.caption)
                                .fontWeight(.semibold)
                                .foregroundColor(.secondary)
                            
                            HStack(alignment: .top, spacing: 8) {
                                Image(systemName: "info.circle")
                                    .foregroundColor(.blue.opacity(0.8))
                                    .padding(.top, 1)
                                
                                Text(unit.note)
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                                    .lineSpacing(4)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(12)
                            .background(Color.blue.opacity(0.06))
                            .cornerRadius(8)
                            .overlay(
                                RoundedRectangle(cornerRadius: 8)
                                    .stroke(Color.blue.opacity(0.12), lineWidth: 1)
                            )
                        }
                        .padding(.top, 10)
                    }
                }
                .padding(20)
            }
            .background(Color(NSColor.windowBackgroundColor))
            .onAppear {
                loadUnitData(unit)
            }
            .onChange(of: unitId) {
                if let currentUnit = viewModel.units.first(where: { $0.id == unitId }) {
                    loadUnitData(currentUnit)
                }
            }
        } else {
            VStack {
                Spacer()
                Image(systemName: "text.bubble")
                    .font(.system(size: 48))
                    .foregroundColor(.secondary.opacity(0.5))
                Text("Select a segment to edit details")
                    .font(.headline)
                    .foregroundColor(.secondary)
                Spacer()
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color(NSColor.windowBackgroundColor))
        }
    }
    
    private func loadUnitData(_ unit: TranslationUnit) {
        targetText = unit.target
        stateSelection = unit.state
    }
    
    private func handleLocalUpdate() {
        guard let unit = viewModel.units.first(where: { $0.id == unitId }) else { return }
        // Prevent update cycles
        if unit.target != targetText || unit.state != stateSelection {
            viewModel.updateUnit(id: unitId, target: targetText, state: stateSelection)
        }
    }
}
