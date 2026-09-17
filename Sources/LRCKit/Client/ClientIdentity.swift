import Foundation

/// The application identity required by LRCLIB.
///
/// Provide your application's name and version together with a project URL or contact
/// email. LRCLIB uses this information to identify applications accessing the service.
public struct ClientIdentity: Sendable, Hashable {
    /// The user-facing name of the calling application.
    public let name: String
    /// The version of the calling application.
    public let version: String
    /// A homepage URL, project URL, or contact email address.
    public let contact: String

    /// Creates an application identity.
    ///
    /// - Parameters:
    ///   - name: A nonempty application name.
    ///   - version: A nonempty version string.
    ///   - contact: A nonempty homepage URL, project URL, or email address.
    /// - Throws: ``ValidationError`` if a field is blank or contains control characters.
    public init(name: String, version: String, contact: String) throws {
        for (field, value) in [("name", name), ("version", version), ("contact", contact)] {
            try requireText(value, field: field)
            guard !value.unicodeScalars.contains(where: { CharacterSet.controlCharacters.contains($0) }) else {
                throw ValidationError.invalidConfiguration("Identity fields cannot contain control characters")
            }
        }
        self.name = name
        self.version = version
        self.contact = contact
    }

    /// The HTTP user-agent value in the form `Name vVersion (contact)`.
    public var userAgent: String { "\(name) v\(version) (\(contact))" }
}
