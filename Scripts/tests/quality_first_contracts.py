"""Static release safeguards; not a substitute for StoreKit or Firebase integration tests."""
import pathlib
import unittest
ROOT = pathlib.Path(__file__).resolve().parents[2]
def source(path): return (ROOT / path).read_text()
class QualityFirstContracts(unittest.TestCase):
    def test_purchase_and_restore_require_active_entitlement(self):
        s = source('MagicPaper/Services/RevenueCatManager.swift')
        purchase = s.split('func purchase(package:', 1)[1].split('// MARK: - Restore', 1)[0]
        restore = s.split('func restorePurchases(', 1)[1].split('// MARK: - Subscription Manager Integration', 1)[0]
        self.assertNotIn('completion(true, nil)', purchase)
        self.assertIn('completion(hasPremium, nil)', restore)
    def test_paywall_does_not_quote_fallback_price(self):
        s = source('MagicPaper/Screens/PaywallView.swift')
        self.assertNotIn('₺999', s)
        self.assertIn('guard !isPurchasing, !isRestoring', s)
    def test_ci_runs_navigation_tests(self):
        s = source('.github/workflows/ios-build.yml')
        self.assertIn('-only-testing:MagicPaperUITests/NavigationFlowTests', s)
    def test_shared_audio_deletion_is_not_silently_ignored(self):
        s = source('MagicPaper/StoryEngineBridge/Account/FirestoreFamilyRemote.swift')
        self.assertNotIn('try? await Storage.storage().reference(withPath: "shares/', s)
    def test_provider_presentation_waits_for_gate_dismissal(self):
        s = source('MagicPaper/Screens/Account/AccountSignInView.swift')
        self.assertIn('.fullScreenCover(item: $gateFor, onDismiss:', s)
        self.assertNotIn('450_000_000', s)
    def test_cloud_checks_oauth_scheme(self):
        s = source('ci_scripts/ci_post_clone.sh')
        self.assertIn('EXPECTED_REVERSED_CLIENT_ID', s)
        self.assertIn('GOOGLE_REVERSED_CLIENT_ID" != "$EXPECTED_REVERSED_CLIENT_ID', s)
if __name__ == '__main__': unittest.main()
