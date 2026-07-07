import SwiftUI

struct ListView: View {
    @ObservedObject var viewModel: XLIFFEditorViewModel
    
    var body: some View {
        VStack(spacing: 0) {
            // Search Bar
            HStack {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(.secondary)
                TextField("Search source, target, notes, or IDs...", text: $viewModel.searchQuery)
                    .textFieldStyle(.plain)
                    .help("Filter segments by source, target, notes, or IDs")
                
                if !viewModel.searchQuery.isEmpty {
                    Button(action: { viewModel.searchQuery = "" }) {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(.secondary)
                    }
                    .buttonStyle(.plain)
                    .help("Clear search query")
                }
            }
            .padding(8)
            .background(Color(NSColor.controlBackgroundColor))
            .cornerRadius(8)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            
            Divider()
            
            // List / Table
            if viewModel.filteredUnits.isEmpty {
                VStack(spacing: 12) {
                    Spacer()
                    Image(systemName: "doc.text.magnifyingglass")
                        .font(.system(size: 40))
                        .foregroundColor(.secondary.opacity(0.8))
                    Text("No matching strings found")
                        .font(.headline)
                        .foregroundColor(.secondary)
                    Spacer()
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color(NSColor.windowBackgroundColor))
            } else {
                Table(viewModel.filteredUnits, selection: $viewModel.selectedUnitId) {
                    TableColumn("ID", value: \.id)
                        .width(min: 80, ideal: 100, max: 150)
                    
                    TableColumn("Source") { unit in
                        Text(unit.source)
                            .lineLimit(1)
                            .truncationMode(.tail)
                    }
                    
                    TableColumn("Target") { unit in
                        if unit.target.isEmpty {
                            Text("Untranslated")
                                .italic()
                                .foregroundColor(.secondary.opacity(0.5))
                                .lineLimit(1)
                        } else {
                            Text(unit.target)
                                .lineLimit(1)
                                .truncationMode(.tail)
                        }
                    }
                    
                    TableColumn("Status") { unit in
                        HStack(spacing: 6) {
                            Circle()
                                .fill(colorForState(unit.state, isTranslated: !unit.target.isEmpty))
                                .frame(width: 8, height: 8)
                            
                            Text(displayNameForState(unit.state, isTranslated: !unit.target.isEmpty))
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                    .width(min: 110, ideal: 120, max: 150)
                }
            }
        }
    }
    
    private func colorForState(_ state: String, isTranslated: Bool) -> Color {
        if !isTranslated {
            return .orange
        }
        
        switch state {
        case XLIFFState.needsTranslation.rawValue:
            return .orange
        case XLIFFState.needsReviewTranslation.rawValue:
            return .blue
        case XLIFFState.final.rawValue:
            return .green
        case XLIFFState.signedOff.rawValue:
            return .purple
        default:
            return .green // Custom or unknown state that has target is translated
        }
    }
    
    private func displayNameForState(_ state: String, isTranslated: Bool) -> String {
        if !isTranslated {
            return "Untranslated"
        }
        
        if state.isEmpty {
            return "Translated"
        }
        
        if let standardState = XLIFFState(rawValue: state) {
            return standardState.displayName
        }
        
        return state.capitalized
    }
}
