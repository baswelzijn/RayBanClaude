import SwiftUI
import UIKit

/// View and manage memory: delete entries, add your own, import from the Claude app.
struct MemoryView: View {
    @ObservedObject var memory: MemoryStore
    @Binding var enabled: Bool

    @State private var newFact = ""
    @State private var showImport = false
    @State private var confirmClear = false

    var body: some View {
        List {
            Group {
                Section {
                    Toggle("Claude onthoudt dingen over jou", isOn: $enabled)
                } footer: {
                    Text("Zeg bijvoorbeeld \"Bas, onthoud dat ik mijn koffie zonder suiker drink\". Claude noteert ook zelf wat op lange termijn belangrijk is. \"Vergeet …\" haalt het weer weg. De lijst staat op deze iPhone en gaat bij elk gesprek naar Claude.")
                }

                if enabled {
                    Section {
                        Button {
                            showImport = true
                        } label: {
                            Label("Importeren uit de Claude-app", systemImage: "square.and.arrow.down.on.square")
                        }
                        HStack {
                            TextField("Zelf toevoegen, bijv. \"Drinkt espresso zonder suiker\"", text: $newFact)
                                .submitLabel(.done)
                                .onSubmit(addFact)
                            Button("Onthoud", action: addFact)
                                .disabled(MemoryStore.clean(newFact).isEmpty)
                        }
                    }

                    Section {
                        if memory.items.isEmpty {
                            Text("Nog niets onthouden.").foregroundStyle(Color.hudMuted)
                        }
                        ForEach(memory.items.reversed()) { item in
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.text)
                                Text(item.created, format: .dateTime.day().month().year())
                                    .font(.hudMono(10)).foregroundStyle(Color.hudMuted)
                            }
                        }
                        .onDelete { offsets in
                            // Display is reversed (newest on top) → convert indices back
                            let count = memory.items.count
                            memory.remove(at: IndexSet(offsets.map { count - 1 - $0 }))
                        }
                    } header: {
                        HUDLabel("Onthouden (\(memory.items.count))")
                    } footer: {
                        Text("Veeg naar links om te wissen.")
                    }

                    if !memory.items.isEmpty {
                        Section {
                            Button("Alles vergeten", role: .destructive) { confirmClear = true }
                        }
                    }
                }
            }
            .hudSection()
        }
        .navigationTitle("Geheugen")
        .hudList()
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showImport) { MemoryImportView(memory: memory) }
        .confirmationDialog("Echt alle \(memory.items.count) items wissen?", isPresented: $confirmClear, titleVisibility: .visible) {
            Button("Alles vergeten", role: .destructive) { memory.clear() }
        }
    }

    private func addFact() {
        guard memory.add(newFact) != nil else { return }
        newFact = ""
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }
}

/// Import from the official Claude app: there you ask Claude for a summary
/// and paste it here. (There is no interface for reading the chats directly.)
struct MemoryImportView: View {
    @ObservedObject var memory: MemoryStore
    @Environment(\.dismiss) private var dismiss

    @State private var text = ""
    @State private var copied = false

    static let prompt = "Vat in korte punten samen wat je blijvend over mij weet uit onze eerdere chats: namen, familie, werk, voorkeuren, plannen en belangrijke afspraken. Eén regel per punt, zonder inleiding."

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    step(1, "Open de Claude-app (of claude.ai) en stuur Claude deze vraag:")
                    Text(Self.prompt)
                        .font(.callout)
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.hudBackground.opacity(0.7), in: RoundedRectangle(cornerRadius: HUDMetrics.radius))
                        .overlay(RoundedRectangle(cornerRadius: HUDMetrics.radius)
                            .strokeBorder(Color.hudLineStrong, lineWidth: HUDMetrics.hairline))
                    Button {
                        UIPasteboard.general.string = Self.prompt
                        copied = true
                    } label: {
                        Label(copied ? "Gekopieerd ✓" : "Vraag kopiëren", systemImage: "doc.on.doc")
                    }
                    step(2, "Kopieer het antwoord van Claude en plak het hieronder.")
                } header: {
                    HUDLabel("Zo werkt het")
                } footer: {
                    Text("Op de pc gaat het makkelijker als je de Claude-app hebt gekoppeld. Zeg daar: \"Zet wat je over mij weet over naar de bril\".")
                }
                .hudSection()

                Section {
                    TextEditor(text: $text)
                        .frame(minHeight: 160)
                        .scrollContentBackground(.hidden)
                    // PasteButton pastes without the "Allow Paste?" prompt
                    PasteButton(payloadType: String.self) { strings in
                        if let pasted = strings.first { text = pasted }
                    }
                } header: {
                    HUDLabel("Antwoord van Claude")
                } footer: {
                    Text("Elke regel wordt een item. Lees alles na en wis wat Claude niet hoeft te weten.")
                }
                .hudSection()
            }
            .hudList()
            .navigationTitle("Uit de Claude-app")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { Button("Annuleren") { dismiss() } }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Importeren") {
                        _ = memory.importLines(text)
                        UINotificationFeedbackGenerator().notificationOccurred(.success)
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .disabled(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }

    private func step(_ number: Int, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            HUDStepBadge(number: number)
            Text(text)
        }
    }
}
