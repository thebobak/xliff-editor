import SwiftUI

struct SidebarView: View {
    @ObservedObject var viewModel: XLIFFEditorViewModel
    
    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            // Header: Language Info
            if let doc = viewModel.document {
                VStack(alignment: .leading, spacing: 8) {
                    Text("LANGUAGES")
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundColor(.secondary)
                    
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Source")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                            Text(doc.sourceLanguage.isEmpty ? "Unknown" : doc.sourceLanguage.uppercased())
                                .font(.headline)
                                .fontWeight(.bold)
                        }
                        
                        Spacer()
                        
                        Image(systemName: "arrow.right.circle.fill")
                            .font(.title2)
                            .foregroundColor(.blue.opacity(0.8))
                        
                        Spacer()
                        
                        VStack(alignment: .trailing, spacing: 4) {
                            Text("Target")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                            
                            TextField("Lang", text: Binding(
                                get: { viewModel.targetLanguageInput },
                                set: { viewModel.updateTargetLanguage($0) }
                            ))
                            .textFieldStyle(.plain)
                            .font(.headline)
                            .fontWeight(.bold)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 60)
                            .help("Enter target language code (e.g. FR, DE, ES)")
                        }
                    }
                    .padding()
                    .background(Color(NSColor.controlBackgroundColor))
                    .cornerRadius(10)
                }
            } else {
                Text("No Document Loaded")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .padding(.top)
            }
            
            Divider()
            
            // Filters list
            VStack(alignment: .leading, spacing: 6) {
                Text("FILTERS")
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundColor(.secondary)
                    .padding(.bottom, 4)
                
                ForEach(StatusFilter.allCases) { filter in
                    Button(action: {
                        viewModel.statusFilter = filter
                    }) {
                        HStack {
                            Image(systemName: iconForFilter(filter))
                                .foregroundColor(colorForFilter(filter))
                                .frame(width: 20, alignment: .leading)
                            
                            Text(filter.rawValue)
                                .foregroundColor(.primary)
                                .font(.body)
                            
                            Spacer()
                            
                            // Badge showing count
                            Text("\(countForFilter(filter))")
                                .font(.caption2)
                                .fontWeight(.bold)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(viewModel.statusFilter == filter ? Color.blue.opacity(0.2) : Color.gray.opacity(0.12))
                                .cornerRadius(6)
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(viewModel.statusFilter == filter ? Color.blue.opacity(0.12) : Color.clear)
                        .cornerRadius(8)
                    }
                    .buttonStyle(.plain)
                    .help(helpForFilter(filter))
                }
            }
            
            Divider()
            
            // Tag Appearance Controls
            VStack(alignment: .leading, spacing: 12) {
                Text("TAG APPEARANCE")
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundColor(.secondary)
                
                VStack(alignment: .leading, spacing: 4) {
                    Text("Style")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                    Picker("", selection: $viewModel.tagStyle) {
                        ForEach(XLIFFEditorViewModel.TagStyle.allCases) { style in
                            Text(style.rawValue).tag(style)
                        }
                    }
                    .pickerStyle(.segmented)
                    .help("Choose if tags should look like pills (colored background) or plain text")
                }
                
                VStack(alignment: .leading, spacing: 4) {
                    Text("Color")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                    Picker("", selection: $viewModel.tagColor) {
                        ForEach(XLIFFEditorViewModel.TagColor.allCases) { color in
                            Text(color.rawValue).tag(color)
                        }
                    }
                    .pickerStyle(.menu)
                    .help("Choose the highlight color for tags")
                }
            }
            .padding(.vertical, 4)
            
            Spacer()
            
            if viewModel.hasUnsavedChanges {
                HStack(spacing: 6) {
                    Circle()
                        .fill(Color.orange)
                        .frame(width: 8, height: 8)
                    Text("Unsaved changes")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .padding(.horizontal, 8)
                .padding(.bottom, 8)
            }
        }
        .padding()
        .frame(minWidth: 200, maxWidth: 300)
    }
    
    private func iconForFilter(_ filter: StatusFilter) -> String {
        switch filter {
        case .all: return "list.bullet"
        case .untranslated: return "circle"
        case .translated: return "checkmark.circle.fill"
        case .needsReview: return "exclamationmark.circle.fill"
        }
    }
    
    private func colorForFilter(_ filter: StatusFilter) -> Color {
        switch filter {
        case .all: return .gray
        case .untranslated: return .orange
        case .translated: return .green
        case .needsReview: return .blue
        }
    }
    
    private func countForFilter(_ filter: StatusFilter) -> Int {
        switch filter {
        case .all: return viewModel.totalCount
        case .untranslated: return viewModel.untranslatedCount
        case .translated: return viewModel.translatedCount
        case .needsReview: return viewModel.needsReviewCount
        }
    }
    
    private func helpForFilter(_ filter: StatusFilter) -> String {
        switch filter {
        case .all: return "Show all translation segments"
        case .untranslated: return "Filter to show only segments without translation"
        case .translated: return "Filter to show only translated segments"
        case .needsReview: return "Filter to show segments flagged as needs-review"
        }
    }
}
