import Foundation

/// The bytes shown in the preview are also the only bytes accepted by the save panel.
struct PreparedDiagnosticReport {
    let data: Data
    let maskedFields: [String: Int]
    let fileName: String
    let issueURL: URL

    init(encoded: Data, excludedIdentifiers: [String]) throws {
        let object = try JSONSerialization.jsonObject(with: encoded)
        var counts: [String: Int] = [:]
        let sanitized = Self.filter(object, key: "", excludedIdentifiers: excludedIdentifiers, counts: &counts)
        let bytes = try JSONSerialization.data(withJSONObject: sanitized, options: [.prettyPrinted, .sortedKeys])
        let decoder = JSONDecoder()
        let day = DateFormatter()
        day.locale = Locale(identifier: "en_US_POSIX")
        day.timeZone = TimeZone(identifier: "UTC")
        day.dateFormat = "yyyy-MM-dd"
        decoder.dateDecodingStrategy = .formatted(day)
        // Also validate that the export still conforms to the schema before allowing sharing.
        let shareable = try decoder.decode(DiagnosticReport.self, from: bytes)
        fileName = DiagnosticReportSharing.fileName(for: shareable)
        issueURL = DiagnosticReportSharing.issueURL(for: shareable)
        maskedFields = counts
        data = bytes
    }

    private static func filter(_ value: Any, key: String, excludedIdentifiers: [String], counts: inout [String: Int]) -> Any {
        if let object = value as? [String: Any] {
            var result: [String: Any] = [:]
            for (field, child) in object {
                result[field] = filter(child, key: field, excludedIdentifiers: excludedIdentifiers, counts: &counts)
            }
            return result
        }
        if let array = value as? [Any] {
            return array.map { filter($0, key: key, excludedIdentifiers: excludedIdentifiers, counts: &counts) }
        }
        guard let text = value as? String, let pattern = formats[key] else { return value }
        let containsIdentifier = excludedIdentifiers.contains {
            !$0.isEmpty && text.range(of: $0, options: .caseInsensitive) != nil
        }
        let looksLikeAddress = text.split(separator: ".").count == 4 &&
            text.split(separator: ".").allSatisfy { UInt8($0) != nil }
        guard !containsIdentifier, !looksLikeAddress, text.range(of: "\\A(?:\(pattern))\\z", options: .regularExpression) != nil else {
            counts[key, default: 0] += 1
            return "[REDACTED]"
        }
        return text
    }

    // Constrain machine-supplied strings to recognizable product/version formats.
    // Other strings in the schema are app-generated labels, enum values or UTC days.
    private static let formats: [String: String] = {
        var fields = [
            "hardwareModel": #"(?:Mac|MacBookAir|MacBookPro|MacBook|Macmini|MacPro|iMac|iMacPro|VirtualMac)[0-9]{1,2},[0-9]{1,2}"#,
            "cpuBrand": #"Apple (?:M[0-9]{1,2}|A[0-9]{1,2})(?: Pro| Max| Ultra)?"#,
            "model": #"APPLE SSD [A-Z]{2}[0-9]{3,5}[A-Z]?"#,
            "modelNumber": #"(?:APPLE SSD )?[A-Z]{2}[0-9]{3,5}[A-Z]?"#,
            "sourceRevision": #"[0-9a-fA-F]{7,40}"#,
            "nandVendor": #"(?i:hynix|sk hynix|toshiba|kioxia|sandisk|samsung|micron)"#,
            "nandMarketingName": #"(?:i?tlc|mlc|slc)_3d_[vg][0-9]{1,2}_[0-9]{1,2}p_[0-9]{2,4}"#,
            "controllerClass": #"AppleANS[0-9]?(?:CGv[0-9]|NVMe)Controller"#,
            "chipID": #"S[0-9]{1,2}E"#,
            "controllerChipID": #"S[0-9]{1,2}E"#,
            "physicalInterconnect": #"(?i:PCI-Express|PCIe|USB|NVMe|Thunderbolt|SATA|Apple Fabric)"#,
            "physicalInterconnectLocation": #"(?i:internal|external)"#,
            "appleNANDStatus": #"(?i:ok|verified|normal|failing)"#
        ]
        for key in ["firmware", "firmwareVersion", "mspVersion", "macOSVersion", "osVersion",
                    "version", "build", "smartctlVersion"] {
            fields[key] = #"[0-9]{1,6}(?:\.[0-9]{1,6}){0,3}"#
        }
        for key in ["osBuild", "sourceBuild", "contractBuild", "matchedContractBuild", "registeredContractBuilds"] {
            fields[key] = #"[0-9]{2}[A-Z][0-9]{1,5}[a-z]?"#
        }
        for key in ["semanticContractVersion", "contractVersion"] {
            fields[key] = #"(?:[0-9]{2}[A-Z][0-9]{1,5}-ftl-all-research-v)?[0-9]+(?:\.[0-9]+){0,3}"#
        }
        return fields
    }()
}
