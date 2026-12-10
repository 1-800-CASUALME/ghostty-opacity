import Foundation

// The Polar settings for the Ghostty Opacity supporter licence. Nothing here is secret.
//
// ProKit (vendor/pro-kit) is compiled into this app by build.sh, so there is no
// `import ProKit`: it is the same module.
//
// ============================================================================================
// Polar SANDBOX ids (wagt.ai org), filled 2026-12-10. Swap for production ids and set
// sandbox: false before a paid release.
// ============================================================================================
enum PolarIDs {
    /// Catalog › Benefits › the Ghostty Opacity "License Keys" benefit (prefix GHOP). A UUID.
    static let benefit = "12273947-52e2-404b-bc40-429d2ea88434"
    /// Catalog › Products › Ghostty Opacity Supporter, $4.99 one-time.
    static let product = "1951db02-3f6a-478c-a423-5c95f48cc104"
    /// Catalog › Products › the $59 bundle, which carries all four apps' benefits.
    static let bundleProduct = "cc5fbdad-4562-488b-8f8b-2fee706bf9fa"
    /// Catalog › Checkout Links › the link for the Ghostty Opacity product.
    static let checkoutURL = "https://sandbox-api.polar.sh/v1/checkout-links/polar_cl_zaGSrFkZ3Yv9Li71asTw1LfER7G6LmW9KRNx63kPVXW/redirect"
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
