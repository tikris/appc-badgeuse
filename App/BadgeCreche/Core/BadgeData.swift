import Foundation

/// Adresse de la crèche et coordonnées utilisées par Wallet pour afficher le badge à proximité.
nonisolated struct CrecheAddress: Codable, Hashable {
    var label: String
    var latitude: Double
    var longitude: Double
    /// Nom de l'établissement (liste des crèches ou Apple Plans), même s'il n'est pas affiché sur le badge.
    var name: String? = nil
}

/// Distance à laquelle Wallet propose le badge sur l'écran verrouillé (`maxDistance` du pass).
/// Wallet plafonne de lui-même à une centaine de mètres pour ce type de pass, et ajoute à cette
/// distance l'imprécision de la position de l'iPhone (souvent quelques dizaines de mètres en ville,
/// téléphone en poche) : le badge apparaît donc en pratique plus tôt que la valeur choisie.
nonisolated enum LockScreenDistance: Int, CaseIterable, Identifiable {
    case door = 10
    case street = 25
    case approach = 50
    case never = 0

    /// Réglage par défaut, et celui des badges créés avant que la distance soit réglable.
    static let standard = door

    var id: Int { rawValue }

    /// Distance en mètres ; nil quand le badge ne doit jamais s'afficher tout seul.
    var meters: Int? { self == .never ? nil : rawValue }

    /// Choix proposés au parent. `street` (25 m) reste lisible pour les badges qui l'ont déjà, mais
    /// ne se distingue guère du réglage le plus serré une fois l'imprécision de la position ajoutée.
    static let choices: [LockScreenDistance] = [.door, .approach, .never]
}

/// Un badge enregistré localement : un par enfant et par crèche. Une nounou ou une famille peut en
/// avoir plusieurs ; chacun est un pass distinct dans Wallet (numéro de série propre).
nonisolated struct BadgeData: Codable, Hashable {
    /// Identifiant stable du pass dans Wallet (permet de le mettre à jour plutôt que d'en créer un second).
    var serialNumber: String
    /// Contenu exact du QR code remis par la crèche.
    var qrPayload: String
    var showsChildName: Bool
    var childFirstName: String
    var childLastName: String
    var crecheName: String
    var address: CrecheAddress
    var updatedAt: Date
    /// Choix du parent pour l'écran verrouillé (valeur de `LockScreenDistance`) ; absent des badges
    /// enregistrés avant que la distance soit réglable.
    var lockScreenMeters: Int? = nil
    /// Affichage limité aux heures d'arrivée et de départ (voir CrecheHours) ; absent des badges
    /// enregistrés avant ce réglage.
    var lockScreenCrecheHoursOnly: Bool? = nil
    /// Code de la porte d'entrée de la crèche, saisi par le parent. Gardé uniquement dans le fichier de
    /// l'app (chiffré, exclu des sauvegardes iCloud) : jamais sur le pass Wallet, synchronisé par iCloud
    /// et visible sur l'écran verrouillé, ni transmis.
    var doorCode: String? = nil

    var lockScreenDistance: LockScreenDistance {
        get { lockScreenMeters.flatMap(LockScreenDistance.init(rawValue:)) ?? .standard }
        set { lockScreenMeters = newValue.rawValue }
    }

    var limitsLockScreenToCrecheHours: Bool {
        get { lockScreenCrecheHoursOnly ?? false }
        set { lockScreenCrecheHoursOnly = newValue }
    }

    /// Code de la porte à afficher dans l'app, nil s'il est vide.
    var displayedDoorCode: String? {
        let code = doorCode?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return code.isEmpty ? nil : code
    }

    /// Nom affiché sur le pass, uniquement si le parent l'a choisi.
    var displayedChildName: String? {
        guard showsChildName else { return nil }
        let name = [childFirstName, childLastName]
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .joined(separator: " ")
        return name.isEmpty ? nil : name
    }

    var displayedCrecheName: String? {
        let name = crecheName.trimmingCharacters(in: .whitespacesAndNewlines)
        return name.isEmpty ? nil : name
    }

    /// Liste enregistrée : tableau JSON, ou badge seul (version 1, un seul badge par iPhone).
    static func list(from data: Data) throws -> [BadgeData] {
        let decoder = JSONDecoder()
        if let badges = try? decoder.decode([BadgeData].self, from: data) {
            return badges
        }
        return [try decoder.decode(BadgeData.self, from: data)]
    }

    /// Nom qui distingue les badges dans l'app (liste, titre). Rien de plus n'apparaît sur le pass.
    var listTitle: String {
        displayedChildName ?? displayedCrecheName ?? address.name ?? "Badge"
    }

    /// Crèche du badge, pour la liste, quand elle n'est pas déjà le titre.
    var listSubtitle: String? {
        let creche = address.name ?? address.label
        return creche == listTitle ? nil : creche
    }

    /// Encodage du QR code : ISO-8859-1 (valeur recommandée par Apple) quand le contenu est en ASCII,
    /// ce qui reproduit les mêmes octets que l'original ; UTF-8 sinon.
    static func messageEncoding(for payload: String) -> String {
        payload.allSatisfy(\.isASCII) ? "iso-8859-1" : "utf-8"
    }
}
