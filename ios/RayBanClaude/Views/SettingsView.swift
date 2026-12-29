import SwiftUI

struct SettingsView: View {
    @ObservedObject var viewModel: SessionViewModel
    @ObservedObject var rayBanManager: RayBanManager
    @ObservedObject var modeManager: ModeManager
    @Environment(\.dismiss) private var dismiss

    @State private var portText = ""
    @State private var testResult: (ok: Bool, text: String)?
    @State private var isTesting = false
    @State private var showRayBanInstructions = false
    @State private var showAddCustomMode = false

    private let accent = Color.hudCyan

    var body: some View {
        NavigationStack {
            List {
                Group {
                    connectionSection
                    directSection
                    memorySection
                    modesSection
                    cameraSection
                    rayBanSection
                    voiceSection
                    aboutSection
                }
                .hudSection()
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Instellingen")
            .hudList()
            .sheet(isPresented: $showRayBanInstructions) { RayBanInstructionsView() }
            .sheet(isPresented: $showAddCustomMode) { AddCustomModeView(modeManager: modeManager) }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Klaar") { dismiss() }.fontWeight(.semibold)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button(viewModel.isConnected ? "Opnieuw verbinden" : "Verbinden") {
                        Task { await viewModel.connect() }
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
            .onAppear { portText = String(viewModel.config.gatewayPort) }
        }
    }

    // MARK: - Connection

    private var connectionSection: some View {
        Section {
            HStack(spacing: 14) {
                let statusColor = viewModel.isConnected ? Color.hudOK : Color.hudBad
                Image(systemName: viewModel.isConnected ? "checkmark.circle.fill" : "xmark.circle.fill")
                    .font(.system(size: 22))
                    .foregroundStyle(statusColor)
                    .hudGlow(statusColor)
                VStack(alignment: .leading, spacing: 2) {
                    Text(viewModel.isConnected ? "Verbonden" : "Niet verbonden")
                        .font(.hudDisplay(15))
                        .textCase(.uppercase)
                        .foregroundStyle(Color.hudInk)
                    Text(connectionDetail)
                        .font(.caption).foregroundStyle(Color.hudMuted)
                }
            }
            .padding(.vertical, 4)

            Picker("Soort verbinding", selection: $viewModel.config.connectionMode) {
                ForEach(ConnectionMode.allCases) { Text($0.label).tag($0) }
            }

            if viewModel.config.connectionMode.usesPC {
                LabeledContent("Pc-adres") {
                    TextField("192.168.178.20", text: $viewModel.config.gatewayHost)
                        .multilineTextAlignment(.trailing)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .keyboardType(.URL)
                }
                LabeledContent("Tailscale-adres") {
                    TextField("100.x.y.z", text: $viewModel.config.remoteHost)
                        .multilineTextAlignment(.trailing)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .keyboardType(.URL)
                }
                LabeledContent("Poort") {
                    // Separate text state: the field used to jump straight back to 18790 when deleting
                    TextField("18790", text: $portText)
                        .multilineTextAlignment(.trailing)
                        .keyboardType(.numberPad)
                        .onChange(of: portText) { _, text in
                            if let port = Int(text), (1024...65535).contains(port) { viewModel.config.gatewayPort = port }
                        }
                }
                LabeledContent("Token") {
                    SecureField("uit het dashboard", text: $viewModel.config.channelToken)
                        .multilineTextAlignment(.trailing)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }

                Button {
                    testConnection()
                } label: {
                    HStack {
                        Label("Verbinding testen", systemImage: "bolt.horizontal.circle")
                        Spacer()
                        if isTesting {
                            ProgressView()
                        } else if let testResult {
                            Text(testResult.text).font(.caption).foregroundStyle(testResult.ok ? Color.hudOK : Color.hudBad)
                        }
                    }
                }
            }
        } header: {
            HUDLabel("Verbinding")
        } footer: {
            Text(connectionFooter)
        }
    }

    private var connectionDetail: String {
        guard viewModel.isConnected else { return "Scan de QR-code of vul de gegevens in" }
        return viewModel.viaTailscale ? "Versleuteld via Tailscale – op je Claude-abonnement" : "Versleuteld verbonden, sleutel klopt"
    }

    private var connectionFooter: String {
        switch viewModel.config.connectionMode {
        case .channel:
            return "Dubbelklik op de pc op start.cmd en scan de QR-code in het dashboard met de iPhone-camera. Tailscale moet aanstaan op de pc en de iPhone: de app verbindt alleen versleuteld. Dit loopt via je Claude-abonnement."
        case .gateway:
            return "Gateway: aparte server op de pc met een Anthropic API-sleutel (betalen per vraag)."
        case .direct:
            return "Zonder pc: de iPhone vraagt het direct aan Claude via internet. Hiervoor is een API-sleutel nodig, zie hieronder."
        }
    }

    // MARK: - No PC

    private var directSection: some View {
        Section {
            LabeledContent("API-sleutel") {
                SecureField("sk-ant-…", text: $viewModel.config.anthropicAPIKey)
                    .multilineTextAlignment(.trailing)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
            }
            if !viewModel.config.anthropicAPIKey.isEmpty && !viewModel.config.hasDirectKey {
                Label("Dit lijkt geen Anthropic API-sleutel (begint met sk-ant-)", systemImage: "exclamationmark.triangle")
                    .font(.caption).foregroundStyle(Color.hudWarn)
            }
            Picker("Model", selection: $viewModel.config.directModel) {
                ForEach(DirectClaudeClient.models) { model in
                    VStack(alignment: .leading) {
                        Text(model.name)
                        Text(model.hint).font(.caption).foregroundStyle(.secondary)
                    }
                    .tag(model.id)
                }
            }
            if viewModel.config.connectionMode.usesPC {
                Toggle("Automatisch als de pc onbereikbaar is", isOn: $viewModel.config.directFallback)
            }
            Toggle("Zoeken op internet (weer, openingstijden …)", isOn: $viewModel.config.webSearchEnabled)
            if let url = URL(string: "https://console.anthropic.com/settings/keys") {
                Link(destination: url) { Label("API-sleutel maken bij Anthropic", systemImage: "key") }
            }
        } header: {
            HUDLabel("Zonder pc")
        } footer: {
            Text("Kosten per vraag: met Opus meestal 1–3 cent, Sonnet ongeveer de helft. Je Claude-abonnement geldt hier niet. De sleutel staat alleen in de sleutelhanger van deze iPhone.")
        }
    }

    // MARK: - Memory

    private var memorySection: some View {
        Section {
            NavigationLink {
                MemoryView(memory: viewModel.memory, enabled: $viewModel.config.memoryEnabled)
            } label: {
                LabeledContent {
                    Text(viewModel.config.memoryEnabled ? "\(viewModel.memory.items.count) items" : "uit")
                } label: {
                    Label("Wat Claude over jou weet", systemImage: "brain.head.profile")
                }
            }
        } header: {
            HUDLabel("Geheugen")
        } footer: {
            Text("\"Bas, onthoud …\" – Claude bewaart het, met of zonder pc.")
        }
    }

    // MARK: - Modes

    private var modesSection: some View {
        Section {
            ForEach(VisionMode.builtInModes) { mode in
                Toggle(isOn: Binding(
                    get: { modeManager.isBuiltInModeVisible(mode.id) },
                    set: { _ in modeManager.toggleBuiltInModeVisibility(id: mode.id) }
                )) {
                    Label { Text(mode.name) } icon: { Image(systemName: mode.icon).foregroundStyle(mode.swiftColor) }
                }
                .disabled(mode.id == VisionMode.general.id)
            }
            ForEach(modeManager.customModes) { mode in
                Label { Text(mode.name) } icon: { Image(systemName: mode.icon).foregroundStyle(mode.swiftColor) }
            }
            .onDelete { indexSet in
                let modes = modeManager.customModes
                indexSet.map { modes[$0].id }.forEach { modeManager.deleteCustomMode(id: $0) }
            }
            Button {
                showAddCustomMode = true
            } label: {
                Label("Eigen stand maken", systemImage: "plus.circle.fill")
            }
        } header: {
            HUDLabel("Standen")
        } footer: {
            Text("Een stand geeft Claude een vakgebied en stijl. Nu actief: \(modeManager.activeMode.name). Veeg naar links om eigen standen te wissen.")
        }
    }

    // MARK: - Camera

    private var cameraSection: some View {
        Section {
            Picker("Camera", selection: $viewModel.activeFrameSource) {
                ForEach(FrameSourceType.allCases) { Label($0.rawValue, systemImage: $0.icon).tag($0) }
            }
            .pickerStyle(.segmented)

            LabeledContent("Status", value: viewModel.frameSourceStatus.label)

            VStack(alignment: .leading) {
                LabeledContent("Beeld naar Claude sturen elke", value: String(format: "%.1f s", viewModel.config.videoFrameInterval))
                Slider(value: $viewModel.config.videoFrameInterval, in: 0.5...5.0, step: 0.5)
            }
            VStack(alignment: .leading) {
                LabeledContent("Fotokwaliteit", value: "\(Int(viewModel.config.videoJPEGQuality * 100)) %")
                Slider(value: $viewModel.config.videoJPEGQuality, in: 0.3...1.0, step: 0.05)
            }
        } header: {
            HUDLabel("Camera")
        } footer: {
            Text("Bij elke vraag gaat het huidige beeld naar Claude. Hogere kwaliteit helpt bij tekst lezen, maar kost meer data.")
        }
    }

    // MARK: - Glasses

    private var rayBanSection: some View {
        Section {
            HStack(spacing: 14) {
                Image(systemName: "eyeglasses").font(.system(size: 22)).foregroundStyle(accent).hudGlow(accent)
                VStack(alignment: .leading, spacing: 2) {
                    Text(rayBanManager.deviceModel ?? rayBanManager.glassesName).font(.body)
                    if rayBanManager.deviceModel != nil {
                        Text(rayBanManager.glassesName).font(.caption).foregroundStyle(.secondary)
                    }
                }
                Spacer()
                if let battery = rayBanManager.batteryLevel {
                    Label("\(battery) %", systemImage: batteryIcon(battery)).font(.caption)
                }
            }
            LabeledContent("Registratie", value: rayBanManager.registrationLabel)
            LabeledContent("Microfoon en stem", value: AudioSessionManager.shared.currentRouteLabel)
            if let open = rayBanManager.hingesOpen {
                LabeledContent("Pootjes", value: open ? "open" : "dicht")
            }
            if let hint = rayBanManager.updateHint {
                Label(hint, systemImage: "arrow.down.circle").font(.caption).foregroundStyle(Color.hudWarn)
            }
            Toggle("Gebaren (experimenteel)", isOn: $viewModel.config.glassesGestures)
            if viewModel.config.glassesGestures, rayBanManager.isRegistered {
                LabeledContent("Gebaren", value: rayBanManager.gesturesActive ? "actief" : "niet actief")
                if let hint = rayBanManager.gestureHint {
                    Label(hint, systemImage: "hand.tap").font(.caption).foregroundStyle(Color.hudWarn)
                }
            }
            if rayBanManager.isRegistered {
                Button("Bril ontkoppelen", role: .destructive) {
                    Task { await rayBanManager.unregister() }
                }
            } else {
                Button {
                    Task { await viewModel.connectGlasses() }
                } label: {
                    Label("Bril koppelen via Meta AI", systemImage: "link.circle.fill")
                }
            }
            Button {
                showRayBanInstructions = true
            } label: {
                Label("Uitleg Ray-Ban Meta", systemImage: "book.closed.fill")
            }
        } header: {
            HUDLabel("Ray-Ban Meta")
        } footer: {
            Text("Eén keer koppelen: de Meta AI-app opent voor je bevestiging. Daarna heeft de bril voorrang en is de iPhone de reserve. De camera van de bril gaat alleen aan als je vraag een foto nodig heeft. Gebaren zijn experimenteel en staan standaard uit.")
        }
    }

    private func batteryIcon(_ level: Int) -> String {
        switch level {
        case ..<15: return "battery.0percent"
        case ..<40: return "battery.25percent"
        case ..<65: return "battery.50percent"
        case ..<90: return "battery.75percent"
        default: return "battery.100percent"
        }
    }

    // MARK: - Language

    private var voiceSection: some View {
        Section {
            Picker("Taal", selection: $viewModel.config.speechLanguage) {
                ForEach(ClaudeConfig.supportedLanguages, id: \.code) { Text($0.name).tag($0.code) }
            }
            VStack(alignment: .leading) {
                LabeledContent("Versturen na stilte van", value: String(format: "%.1f s", viewModel.config.speechPauseThreshold))
                Slider(value: $viewModel.config.speechPauseThreshold, in: 0.5...3.0, step: 0.25)
            }
            Toggle("Reageer op \"Bas\"", isOn: $viewModel.config.wakeWordEnabled)
            Toggle("Na het antwoord nog even luisteren", isOn: $viewModel.config.autoListen)
            Toggle("Blijf luisteren als de iPhone vergrendeld is", isOn: $viewModel.config.listenWhenLocked)
            Toggle("Scherm aan houden als de app open is", isOn: $viewModel.config.keepScreenOn)

            if viewModel.config.connectionMode != .channel {
                LabeledContent("ElevenLabs-sleutel") {
                    SecureField("optioneel", text: $viewModel.config.elevenLabsAPIKey)
                        .multilineTextAlignment(.trailing)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }
                if !viewModel.config.elevenLabsAPIKey.isEmpty {
                    Picker("Stem", selection: $viewModel.config.elevenLabsVoiceId) {
                        ForEach(ElevenLabsVoice.allVoices) { Text("\($0.name) – \($0.description)").tag($0.id) }
                    }
                }
            }
        } header: {
            HUDLabel("Taal en stem")
        } footer: {
            Text((viewModel.config.wakeWordEnabled
                  ? "De app luistert handsfree, ook als de iPhone vergrendeld is (je ziet dan het oranje microfoonpuntje). Zeg \"Bas\" of \"Hey Bas\" en stel je vraag. "
                  : "")
                 + (viewModel.config.connectionMode == .channel
                 ? "Standaard hoor je de gratis iPhone-stem. Tip: download bij iOS-instellingen → Toegankelijkheid → Gesproken materiaal → Stemmen een betere Nederlandse stem."
                 : "Zonder ElevenLabs-sleutel hoor je de gratis iPhone-stem."))
        }
    }

    // MARK: - About

    private var aboutSection: some View {
        Section {
            LabeledContent("Versie", value: "\(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "–") (build \(Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "–"))")
            if let url = URL(string: "https://github.com/baswelzijn/RayBanClaude") {
                Link(destination: url) { Label("Project op GitHub", systemImage: "chevron.left.forwardslash.chevron.right") }
            }
        } header: {
            HUDLabel("Over RayBan Claude")
        } footer: {
            Text("Open source (MIT), afgeleid van visionclaude. Onofficieel project, niet verbonden aan Meta, Ray-Ban/EssilorLuxottica of Anthropic.")
        }
    }

    private func testConnection() {
        isTesting = true
        testResult = nil
        Task {
            do {
                try await viewModel.bridge.checkAuthorized()
                testResult = (true, "OK – sleutel klopt")
                UINotificationFeedbackGenerator().notificationOccurred(.success)
            } catch {
                testResult = (false, error.localizedDescription)
                UINotificationFeedbackGenerator().notificationOccurred(.error)
            }
            isTesting = false
        }
    }
}

// MARK: - Custom mode

struct AddCustomModeView: View {
    @ObservedObject var modeManager: ModeManager
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var selectedIcon = "star.fill"
    @State private var selectedColor = "#E87B35"
    @State private var systemPrompt = ""
    @State private var quickActionsText = ""

    private let iconOptions = [
        "star.fill", "heart.fill", "flame.fill", "leaf.fill", "hammer.fill", "paintbrush.fill", "wrench.fill", "scissors",
        "cart.fill", "bag.fill", "house.fill", "car.fill", "cross.case.fill", "stethoscope", "pill.fill", "book.fill",
        "graduationcap.fill", "music.note", "camera.fill", "fork.knife", "cup.and.saucer.fill", "pawprint.fill",
        "map.fill", "lightbulb.fill",
    ]
    private let colorOptions = [
        "#E87B35", "#EF4444", "#F59E0B", "#EAB308", "#22C55E", "#06B6D4",
        "#3B82F6", "#6366F1", "#A855F7", "#EC4899", "#F43F5E", "#84CC16",
    ]

    var body: some View {
        NavigationStack {
            Form {
                Group {
                    Section(hud: "Naam") {
                        TextField("bijv. Kok, Tuinman, Leraar", text: $name)
                    }
                    Section(hud: "Pictogram") {
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 8), spacing: 8) {
                            ForEach(iconOptions, id: \.self) { icon in
                                let isSelected = selectedIcon == icon
                                Button { selectedIcon = icon } label: {
                                    Image(systemName: icon)
                                        .frame(width: 34, height: 34)
                                        .foregroundStyle(isSelected ? Color.white : Color.hudInk)
                                        .background(RoundedRectangle(cornerRadius: HUDMetrics.radius)
                                            .fill(isSelected ? (Color(hex: selectedColor) ?? .orange) : Color.hudSurface))
                                        .overlay(RoundedRectangle(cornerRadius: HUDMetrics.radius)
                                            .strokeBorder(isSelected ? Color.clear : Color.hudLine, lineWidth: HUDMetrics.hairline))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    Section(hud: "Kleur") {
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 6), spacing: 8) {
                            ForEach(colorOptions, id: \.self) { hex in
                                Button { selectedColor = hex } label: {
                                    Circle()
                                        .fill(Color(hex: hex) ?? .orange)
                                        .frame(width: 34, height: 34)
                                        .overlay(Circle().strokeBorder(.white, lineWidth: selectedColor == hex ? 3 : 0))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    Section {
                        TextEditor(text: $systemPrompt)
                            .frame(minHeight: 110)
                            .scrollContentBackground(.hidden)
                    } header: {
                        HUDLabel("Instructies voor Claude")
                    } footer: {
                        Text("Beschrijf het vakgebied en de stijl, bijv. \"Je bent een kok. Herken ingrediënten en stel snelle gerechten voor.\"")
                    }
                    Section {
                        TextField("Wat is dit?, Hoe maak ik dit klaar?", text: $quickActionsText)
                    } header: {
                        HUDLabel("Snelle vragen (met komma's ertussen)")
                    }
                }
                .hudSection()
            }
            .hudList()
            .navigationTitle("Nieuwe stand")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { Button("Annuleren") { dismiss() } }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Bewaren") { save() }
                        .fontWeight(.semibold)
                        .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty
                                  || systemPrompt.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }

    private func save() {
        let actions = quickActionsText.split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        modeManager.addCustomMode(
            name: name.trimmingCharacters(in: .whitespaces),
            icon: selectedIcon,
            color: selectedColor,
            prompt: systemPrompt.trimmingCharacters(in: .whitespacesAndNewlines),
            quickActions: actions
        )
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        dismiss()
    }
}

// MARK: - Glasses guide

struct RayBanInstructionsView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Group {
                    Section(hud: "Dit heb je nodig") {
                        Text("Ray-Ban Meta (Gen 1 of Gen 2), Oakley Meta of Meta Ray-Ban Display")
                        Text("Meta AI-app (versie 290 of nieuwer), met de bril gekoppeld")
                        Text("Nieuwste brilsoftware (V128 of nieuwer) – de Meta AI-app meldt updates")
                        linkRow("Meta AI-app downloaden", "https://apps.apple.com/app/meta-ai/id1662457680")
                    }
                    Section(hud: "1 · Developer Mode aanzetten") {
                        step(1, "Meta AI-app → Settings → App Info → tik 5 keer op het versienummer → Developer Mode aan")
                        step(2, "Zet de bril uit en weer aan")
                        Text("Developer Mode kan na een update uitgaan. Zet het dan opnieuw aan.")
                            .font(.caption).foregroundStyle(Color.hudMuted)
                    }
                    Section(hud: "2 · Koppelen in RayBan Claude") {
                        step(3, "Instellingen → \"Bril koppelen via Meta AI\"")
                        step(4, "Tik in de Meta AI-app op toestaan – je komt hier terug")
                        step(5, "Kies rechtsonder \"Bril\" en geef toestemming voor de camera")
                    }
                    Section(hud: "Tips") {
                        Text("Klap de pootjes open – dicht stopt het beeld.")
                        Text("Eén tik op het touchpad pauzeert de verbinding, nog een tik hervat die.")
                        Text("Met gebaren aan: dubbeltik op het touchpad en Claude luistert direct. Kort op de fotoknop: foto, en Claude vertelt wat je ziet.")
                        Text("Met gebaren aan kan vegen op het pootje het volume soms niet aanpassen.")
                        Text("Claude kan zelf een scherpe foto maken, bijvoorbeeld om tekst te lezen.")
                        Text("Onder 10% batterij weigert de bril de camera.")
                    }
                    Section(hud: "Problemen?") {
                        Text("Geen bril gevonden: staat hij aan, zijn de pootjes open en is hij verbonden in de Meta AI-app?")
                        Text("\"Device not available\": zet de bril uit en aan en verbind opnieuw.")
                        linkRow("Meta Wearables docs", "https://wearables.developer.meta.com/docs/develop/")
                    }
                }
                .hudSection()
            }
            .hudList()
            .navigationTitle("Ray-Ban Meta instellen")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) { Button("Klaar") { dismiss() }.fontWeight(.semibold) }
            }
        }
    }

    private func step(_ number: Int, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            HUDStepBadge(number: number)
            Text(text)
        }
    }

    @ViewBuilder
    private func linkRow(_ title: String, _ urlString: String) -> some View {
        if let url = URL(string: urlString) {
            Link(destination: url) { Label(title, systemImage: "arrow.up.right.square") }
        }
    }
}
