/// Exact accepted payload bytes; never substitute a current catalog for this source.
public enum P56PinnedSource {
    /// v5 is the release name of the v4 books: the same bytes except
    /// `packageVersion` and `productionEnabled: true` (1 Aralık 2026,
    /// TestFlight-first launch). `Content/Pilots/five-friends-56-runtime-v5/build_release_package.py`
    /// derives it from v4 and the tests revert that diff back to `v4SHA256`.
    public static let packageVersion = "five-friends-56-runtime-v5"
    public static let sha256 = "463b6c84cb3bdf170579c88ad94416313f73f91f85bc9988e11cc11497b863eb"
    public static let v4PackageVersion = "five-friends-56-runtime-v4"
    public static let v4SHA256 = "c06a5dfc3f586eae5d837926cab915be6b22480c20e11e02c9ea7fd5894990d6"
    public static let v3SHA256 = "855870c8462f167b4031058897c2ddfc8c5f513802ad057758c86e3ff5316c3c"
    public static let v2SHA256 = "a060322180f45e81bb5be91f168b78bcebd4cd66783f9e434c9b8115454b6837"
    public static let v1SHA256 = "28773f03bc59060cdfae95961dbfa14e319e141633a7e79ead6ce93eb90d7adc"

    /// The package whose books (and so whose reviewed art rules) a source
    /// carries. The v5 release pin carries the v4 books byte for byte, so art
    /// reviewed against v4 stays valid for it; every other source is its own
    /// content. Only the exact pinned digest maps: a different v5 never does.
    public static func contentBase(of reference: P56SourceReference) -> P56SourceReference {
        guard reference.schemaVersion == 1, reference.packageVersion == packageVersion,
              reference.payloadSHA256 == sha256, reference.engineBehaviorID == P56Engine.behaviorID else {
            return reference
        }
        return P56SourceReference(packageVersion: v4PackageVersion, payloadSHA256: v4SHA256,
                                  engineBehaviorID: reference.engineBehaviorID)
    }
}
