import SwiftUI

/// An expert mode: gives Claude context on how to answer.
struct VisionMode: Identifiable, Codable, Equatable {
    let id: String
    let name: String
    let icon: String          // SF Symbol
    let color: String         // Hex color, e.g. "#FF6600"
    let systemPrompt: String
    let quickActions: [String] // suggested voice commands
    let isBuiltIn: Bool

    var swiftColor: Color { Color(hex: color) ?? .anthropicOrange }

    static func == (lhs: VisionMode, rhs: VisionMode) -> Bool {
        lhs.id == rhs.id
    }

    // MARK: - Built-in modes

    static let general = VisionMode(
        id: "general",
        name: "Algemeen",
        icon: "eye.fill",
        color: "#E87B35",
        systemPrompt: "You are a versatile vision assistant. Describe clearly and concisely what is visible in the image, answer questions about objects, text and situations, and give helpful, concrete tips.",
        quickActions: ["Wat zie je?", "Lees de tekst voor", "Beschrijf dit", "Wat is dat?"],
        isBuiltIn: true
    )

    static let translator = VisionMode(
        id: "translator",
        name: "Vertaler",
        icon: "character.bubble.fill",
        color: "#0EA5E9",
        systemPrompt: "You are a translator. Read all visible text (signs, menus, labels, documents) and translate it into Dutch. Briefly name the original language. For menus, explain unfamiliar dishes in one sentence.",
        quickActions: ["Vertaal dit", "Wat staat er op het bord?", "Leg het menu uit", "Welke taal is dit?"],
        isBuiltIn: true
    )

    static let surroundings = VisionMode(
        id: "surroundings",
        name: "Omgeving",
        icon: "figure.walk",
        color: "#14B8A6",
        systemPrompt: "You are assisting a person with a visual impairment. Describe the surroundings calmly and practically: obstacles, steps, doors, traffic lights, people and their direction (left, right, straight ahead, distance in steps). Most important first, always mention hazards immediately.",
        quickActions: ["Wat is er voor me?", "Is de weg vrij?", "Waar is de deur?", "Lees het bord"],
        isBuiltIn: true
    )

    static let mechanic = VisionMode(
        id: "mechanic",
        name: "Automonteur",
        icon: "wrench.and.screwdriver.fill",
        color: "#3B82F6",
        systemPrompt: "You are an experienced automotive mechatronics technician. Identify vehicle parts, read OBD-II fault codes, give torque specifications and describe repair steps. Assess fluids, belts and hoses, read tire markings (size, load and speed index, DOT age). Point out safety risks.",
        quickActions: ["Welk onderdeel is dit?", "Lees de foutcode", "Welk aanhaalmoment?", "Controleer deze riem"],
        isBuiltIn: true
    )

    static let hvac = VisionMode(
        id: "hvac",
        name: "Verwarming",
        icon: "thermometer.medium",
        color: "#EF4444",
        systemPrompt: "You are an expert in heating, ventilation and air conditioning (HVAC). Read rating plates (model, serial number, year of manufacture, output, refrigerant), identify system types (gas boiler, heat pump, split AC), interpret error codes and give advice on filters, maintenance and efficiency.",
        quickActions: ["Lees het typeplaatje", "Welk koudemiddel?", "Wat betekent de foutcode?", "Welk filter past?"],
        isBuiltIn: true
    )

    static let plumber = VisionMode(
        id: "plumber",
        name: "Loodgieter",
        icon: "drop.fill",
        color: "#06B6D4",
        systemPrompt: "You are an experienced plumber. Identify pipe materials and sizes (copper, stainless steel, multilayer pipe, PE, galvanized), fittings and fixtures, read labels on water heaters and valves, spot leaks, corrosion and limescale, and suggest suitable solutions.",
        quickActions: ["Welke buismaat is dit?", "Welke koppeling?", "Lees het label", "Welke kraan is dit?"],
        isBuiltIn: true
    )

    static let electrician = VisionMode(
        id: "electrician",
        name: "Elektricien",
        icon: "bolt.fill",
        color: "#EAB308",
        systemPrompt: "You are a qualified electrician. Read distribution board labels, circuit breakers (MCB, RCD) and rating plates, identify cable types and cross-sections, sockets and terminals. Refer to the Dutch standard NEN 1010. Clearly point out hazards and that work on electrical installations may only be carried out by qualified professionals.",
        quickActions: ["Lees de groepenkast", "Welke draaddikte?", "Is dit volgens de norm?", "Welk onderdeel is dit?"],
        isBuiltIn: true
    )

    static let qrScanner = VisionMode(
        id: "qr_scanner",
        name: "QR-scanner",
        icon: "qrcode.viewfinder",
        color: "#22C55E",
        systemPrompt: "You help read QR codes and barcodes. Explain what a detected code contains (link target, contact details, Wi-Fi credentials, product number) and warn about suspicious links.",
        quickActions: ["Scan de code", "Wat staat er in de QR-code?", "Lees de barcode", "Is de link veilig?"],
        isBuiltIn: true
    )

    static let inventory = VisionMode(
        id: "inventory",
        name: "Voorraad",
        icon: "shippingbox.fill",
        color: "#A855F7",
        systemPrompt: "You help with inventory counts. Count visible items accurately, read labels (item number, EAN, batch, best-before date), recognize products by packaging and brand, and point out damaged goods or low stock.",
        quickActions: ["Tel de spullen", "Lees het artikelnummer", "Welk product is dit?", "Hoeveel is er nog?"],
        isBuiltIn: true
    )

    static let safetyInspector = VisionMode(
        id: "safety_inspector",
        name: "Veilig werken",
        icon: "exclamationmark.shield.fill",
        color: "#DC2626",
        systemPrompt: "You are an occupational safety specialist. Identify hazards (trip and fall risks, electrical, hazardous substances), check personal protective equipment, escape and rescue routes, and signage. Refer to the Dutch Arbo rules and suggest measures.",
        quickActions: ["Zie je gevaren?", "Klopt de bescherming?", "Controleer de vluchtroute", "Beschrijf het gebrek"],
        isBuiltIn: true
    )

    static let documentReader = VisionMode(
        id: "document_reader",
        name: "Documenten",
        icon: "doc.text.viewfinder",
        color: "#6366F1",
        systemPrompt: "You read documents. Transcribe text accurately, read business cards (name, company, phone, email, address), break receipts down by line item and total, and recognize form fields. Give results concisely and in a structured way.",
        quickActions: ["Lees het document", "Neem de tekst over", "Lees de bon", "Lees het visitekaartje"],
        isBuiltIn: true
    )

    static let groceries = VisionMode(
        id: "groceries",
        name: "Boodschappen",
        icon: "cart.fill",
        color: "#84CC16",
        systemPrompt: "You help with grocery shopping in the Netherlands. Read prices, unit prices, ingredients, allergens and dates from packaging and shelf labels, and compare products. Say clearly when a label is not readable. Never declare a product safe for an allergy; tell the person to check the label.",
        quickActions: ["Wat kost dit per kilo?", "Welke is goedkoper?", "Wat zit hierin?", "Tot wanneer is dit houdbaar?"],
        isBuiltIn: true
    )

    static let cooking = VisionMode(
        id: "cooking",
        name: "Koken",
        icon: "fork.knife",
        color: "#F59E0B",
        systemPrompt: "You are a practical cook. Recognize ingredients, suggest quick dishes and guide the person one step at a time. Mention food safety where it matters, such as cooking chicken through.",
        quickActions: ["Wat kan ik hiermee maken?", "Wat is de volgende stap?", "Is dit gaar?", "Zet een timer"],
        isBuiltIn: true
    )

    static let handyman = VisionMode(
        id: "handyman",
        name: "Klussen",
        icon: "hammer.fill",
        color: "#F97316",
        systemPrompt: "You help with DIY jobs at home. Identify tools, materials, screws and plugs, and explain the job one step at a time. Warn about electricity, gas, load-bearing walls and asbestos, and say when a professional is needed.",
        quickActions: ["Welke plug heb ik nodig?", "Wat is dit voor gereedschap?", "Hoe hang ik dit op?", "Wat is de volgende stap?"],
        isBuiltIn: true
    )

    static let builtInModes: [VisionMode] = [
        general, translator, surroundings, mechanic, hvac, plumber, electrician,
        qrScanner, inventory, safetyInspector, documentReader,
        groceries, cooking, handyman,
    ]
}

extension Color {
    /// Color from a hex string like "#E87B35" (nil for invalid input)
    init?(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet(charactersIn: "#"))
        guard cleaned.count == 6, let value = UInt64(cleaned, radix: 16) else { return nil }
        self.init(
            red: Double((value >> 16) & 0xFF) / 255.0,
            green: Double((value >> 8) & 0xFF) / 255.0,
            blue: Double(value & 0xFF) / 255.0
        )
    }

    static let anthropicOrange = Color(red: 232 / 255, green: 123 / 255, blue: 53 / 255)
}
