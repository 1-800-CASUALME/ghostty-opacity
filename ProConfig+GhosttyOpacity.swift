import Foundation

// The Polar settings for the Ghostty Opacity supporter licence. Nothing here is secret.
//
// ProKit (vendor/pro-kit) is compiled into this app by build.sh, so there is no
// `import ProKit`: it is the same module.
//
// ============================================================================================
// PASTE YOUR POLAR SANDBOX IDS HERE, one line each. Until then the app builds and runs:
// Buy opens the wagtai storefront on sandbox.polar.sh, and no key activates.
// ============================================================================================
enum PolarIDs {
    /// Catalog › Benefits › the Ghostty Opacity "License Keys" benefit (prefix GHOP). A UUID.
    static let benefit = "00000000-0000-0000-0000-000000000000" // PLACEHOLDER
    /// Catalog › Products › Ghostty Opacity Supporter, $4.99 one-time.
    static let product = "PLACEHOLDER-ghostty-opacity-product-id"
    /// Catalog › Products › the $59 bundle, which carries all four apps' benefits.
    static let bundleProduct = "PLACEHOLDER-bundle-product-id"
    /// Catalog › Checkout Links › the link for the Ghostty Opacity product.
    static let checkoutURL = "https://sandbox.polar.sh/wagtai" // PLACEHOLDER
}

extension ProConfig {
    /// A supporter licence: the key unlocks nothing, the app stays whole for everyone, and the
    /// activation screen says thanks.
    static let ghosttyOpacity = ProConfig(
        appName: "Ghostty Opacity",
        productName: "Ghostty Opacity Supporter",
        organizationID: "b105310a-3f1c-46ad-af23-65b55c76e9dd",
        organizationSlug: "wagtai",
        benefits: [
            ProBenefit(
                id: PolarIDs.benefit,
                plan: .oneTime,
                unlocks: [],
                productIDs: [PolarIDs.product, PolarIDs.bundleProduct]
            ),
        ],
        checkoutURL: URL(string: PolarIDs.checkoutURL) ?? URL(string: "https://sandbox.polar.sh/wagtai")!,
        sandbox: true // sandbox ids above; switch to false with production ids
        // officialTeamID: nothing is gated, so source builds need no special case.
    )
}
