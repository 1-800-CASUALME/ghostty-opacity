// Checks ProConfig+GhosttyOpacity.swift after you paste Polar ids into it.
// Run it with scripts/check-pro-config.sh. Built without -O, so ProKit's own
// asserts (organization and benefit ids must be UUIDs) run too.

import Foundation

@main
struct CheckProConfig {
    static func main() {
        let config = ProConfig.ghosttyOpacity
        var problems: [String] = []

        if UUID(uuidString: config.organizationID) == nil {
            problems.append("organizationID is not a UUID: \(config.organizationID)")
        }
        for benefit in config.benefits {
            if UUID(uuidString: benefit.id) == nil {
                problems.append("benefit id is not a UUID: \(benefit.id)")
            }
            if !benefit.unlocks.isEmpty {
                problems.append("a supporter licence unlocks nothing, but this one lists \(benefit.unlocks.sorted())")
            }
        }
        if config.checkoutURL.scheme != "https" {
            problems.append("checkoutURL is not https: \(config.checkoutURL)")
        }
        if config.sandbox, config.checkoutURL.host?.hasPrefix("sandbox") != true {
            problems.append("sandbox is on but checkoutURL is not a sandbox link: \(config.checkoutURL)")
        }

        let placeholders = [PolarIDs.benefit, PolarIDs.product, PolarIDs.bundleProduct].filter {
            $0.hasPrefix("PLACEHOLDER") || $0 == "00000000-0000-0000-0000-000000000000"
        }
        if !placeholders.isEmpty {
            print("Still placeholders (fine until the Polar products exist): \(placeholders.count) of 3 ids")
        }

        if problems.isEmpty {
            print("ProConfig.ghosttyOpacity looks right (\(config.sandbox ? "sandbox" : "production")).")
        } else {
            problems.forEach { print("✗ \($0)") }
            exit(1)
        }
    }
}
