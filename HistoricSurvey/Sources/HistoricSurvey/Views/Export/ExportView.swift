import SwiftUI
import CoreData

/// Export screen with format picker, validation issues list, and export/share actions.
struct ExportView: View {
    @ObservedObject var viewModel: ExportViewModel
    @Environment(\.managedObjectContext) private var context
    @State private var showShareSheet = false
    @State private var showPDFPreview = false
    @State private var pdfData: Data?

    private let formats = ["pdf", "json", "csv", "dxf"]
    private let formatLabels = ["PDF", "JSON", "CSV", "DXF"]

    var body: some View {
        VStack(spacing: 0) {
            // Format picker
            Picker("Export Format", selection: $viewModel.selectedFormat) {
                ForEach(Array(zip(formats, formatLabels)), id: \.0) { format, label in
                    Text(label).tag(format)
                }
            }
            .pickerStyle(.segmented)
            .padding()

            Divider()

            // Validation issues list
            if !viewModel.validationIssues.isEmpty {
                List {
                    Section(header: Text("Validation Issues")) {
                        ForEach(viewModel.validationIssues) { issue in
                            HStack(spacing: 8) {
                                Image(systemName: issue.severity == .error
                                      ? "xmark.circle.fill"
                                      : "exclamationmark.triangle.fill")
                                    .foregroundColor(issue.severity == .error ? .red : .orange)

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(issue.message)
                                        .font(.subheadline)
                                    if let field = issue.field {
                                        Text(field)
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                    }
                                }
                            }
                        }
                    }
                }
                .listStyle(.insetGrouped)
            } else {
                Spacer()
                VStack(spacing: 12) {
                    Image(systemName: "checkmark.circle")
                        .font(.system(size: 48))
                        .foregroundColor(.green)
                    Text("No validation issues")
                        .font(.headline)
                        .foregroundColor(.secondary)
                }
                Spacer()
            }

            Divider()

            // Export and share buttons
            VStack(spacing: 12) {
                if viewModel.isExporting {
                    ExportProgressView(
                        progress: viewModel.exportProgress,
                        onCancel: {
                            viewModel.isExporting = false
                        }
                    )
                } else {
                    Button(action: {
                        Task {
                            await viewModel.export(format: viewModel.selectedFormat, context: context)
                        }
                    }) {
                        Label("Export \(formatLabels[formats.firstIndex(of: viewModel.selectedFormat) ?? 0])",
                              systemImage: "square.and.arrow.down")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    .disabled(!viewModel.canExport)

                    if let fileURL = viewModel.exportedFileURL {
                        HStack(spacing: 16) {
                            if viewModel.selectedFormat == "pdf" {
                                Button(action: {
                                    if let data = try? Data(contentsOf: fileURL) {
                                        pdfData = data
                                        showPDFPreview = true
                                    }
                                }) {
                                    Label("Preview", systemImage: "eye")
                                        .frame(maxWidth: .infinity)
                                }
                                .buttonStyle(.bordered)
                                .controlSize(.large)
                            }

                            Button(action: {
                                showShareSheet = true
                            }) {
                                Label("Share", systemImage: "square.and.arrow.up")
                                    .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.large)
                        }
                    }
                }
            }
            .padding()
        }
        .navigationTitle("Export Survey")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            viewModel.validateForExport()
        }
        .sheet(isPresented: $showShareSheet) {
            if let fileURL = viewModel.exportedFileURL {
                ShareSheet(activityItems: [fileURL])
            }
        }
        .sheet(isPresented: $showPDFPreview) {
            if let data = pdfData {
                NavigationStack {
                    PDFPreviewView(data: data)
                        .navigationTitle("PDF Preview")
                        .navigationBarTitleDisplayMode(.inline)
                        .toolbar {
                            ToolbarItem(placement: .cancellationAction) {
                                Button("Done") {
                                    showPDFPreview = false
                                }
                            }
                        }
                }
            }
        }
    }
}

// MARK: - ShareSheet (UIActivityViewController wrapper)

private struct ShareSheet: UIViewControllerRepresentable {
    let activityItems: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: activityItems, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
