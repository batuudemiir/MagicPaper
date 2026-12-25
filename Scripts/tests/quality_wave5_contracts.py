import json, pathlib, re, unittest
ROOT=pathlib.Path(__file__).resolve().parents[2]
def read(p): return (ROOT/p).read_text()
class Wave5(unittest.TestCase):
    def test_translation_catalog(self):
        d=json.loads(read('MagicPaper/Screens/Localizable.xcstrings'))
        self.assertEqual(d['sourceLanguage'],'tr')
        self.assertGreaterEqual(len(d['strings']),207)
        for key,entry in d['strings'].items():
            unit=entry['localizations']['en']['stringUnit']
            self.assertEqual(unit['state'],'translated',key)
            self.assertTrue(unit['value'].strip(),key)
            self.assertEqual(re.findall(r'%[0-9$]*(?:[a-z]+|@)',key),re.findall(r'%[0-9$]*(?:[a-z]+|@)',unit['value']),key)
            self.assertEqual(re.findall(r'https://[^)\s]+',key),re.findall(r'https://[^)\s]+',unit['value']),key)
    def test_root_locale_not_overridden(self):
        self.assertNotIn('.environment(\\.locale, Locale(identifier: "tr_TR"))', read('MagicPaper/DesignSystem/Pastel/MPTypography.swift'))
    def test_ui_labels_and_tab_locator(self):
        self.assertIn('LocalizedStringKey(title)',read('MagicPaper/DesignSystem/Pastel/MPButtons.swift'))
        # 78c7aa01: alt çubuk sistemin TabView'ından KidTabBar'a taşındı.
        s=read('MagicPaper/DesignSystem/Pastel/MPNavigationChrome.swift')
        self.assertEqual(s.count('MPAppLanguage.interfaceText("Masal yaz", locale: interfaceLocale)'),1)
        self.assertEqual(s.count('Text(verbatim: createLabel)'),2)
        self.assertIn('.accessibilityLabel(createLabel)',s)
    def test_release_stays_gated(self):
        self.assertIn('releasedLanguages: Set<Self> = [.turkish]',read('MagicPaper/Helpers/MPAppLanguage.swift'))
    def test_date_and_creation_locale_propagation(self):
        self.assertIn('locale: interfaceLocale',read('MagicPaper/Views/LibraryView.swift'))
        self.assertIn('locale: interfaceLocale',read('MagicPaper/Views/HomeView.swift'))
        self.assertIn('interfaceFormat("%@ için nasıl bir masal?"',read('MagicPaper/Screens/StoryCreation/StoryModeStep.swift'))
    def test_reader_and_store_use_locale_without_replacing_story_or_price(self):
        self.assertIn('interfaceFormat("Sayfa %@"',read('MagicPaper/Screens/StoryReader/StoryReaderView.swift'))
        s=read('MagicPaper/Screens/PaywallView.swift')
        self.assertIn('revenueCat.localizedPrice(for: tier',s)
        self.assertIn('interfaceFormat("İlk %@ gün ücretsiz, sonra "',s)
        self.assertIn('İlk 1 gün ücretsiz, sonra ',s)
        self.assertIn('Text(pagePreviews[page])',read('MagicPaper/Screens/StoryReader/ReaderChrome.swift'))
    def test_account_confirmation_word_matches_input_locale(self):
        s=read('MagicPaper/Screens/Account/AccountSettings.swift')
        self.assertIn('interfaceText("SİL", locale: interfaceLocale)',s)
        self.assertIn('uppercased(with: interfaceLocale) == confirmWord',s)
        self.assertIn('.disabled(!confirmed || step != nil || isExporting)',s)
        self.assertIn('guard confirmed, step == nil else { return }',s)
        self.assertIn('interfaceFormat("Onaylamak için %@ yaz"',s)
    def test_dynamic_badge_and_ending_copy(self):
        catalog=json.loads(read('MagicPaper/Screens/Localizable.xcstrings'))['strings']
        for key in ('%@ tarihinde kazandın.', '%@ tarihinde ulaştın.', 'Yıldızın %@ oldu!', 'Yeni rozet: %@!', 'Bravo, %@!', 'İyi geceler, %@.'):
            self.assertIn(key,catalog)
        self.assertIn('setLocalizedDateFormatFromTemplate("MMMMd")',read('MagicPaper/Screens/Badges/MPBadgeMemories.swift'))
        for screen in ('BadgePlaceView', 'BadgeCardView'):
            self.assertIn('earnedLine($0, locale: interfaceLocale)',read(f'MagicPaper/Screens/Badges/{screen}.swift'))
        self.assertIn('goodNight(story.childName, locale: interfaceLocale)',read('MagicPaper/Screens/StoryReader/StoryEndingLeaf.swift'))
    def test_story_language_checked_before_routing(self):
        manager=read('MagicPaper/Services/StoryGenerationManager.swift')
        self.assertIn('if let mode, context.requestedLanguage == .turkish {',manager)
        service=read('MagicPaper/StoryEngineBridge/OfflineStoryService.swift')
        self.assertIn('context.requestedLanguage == .english,',service)
        self.assertIn('if context.requestedLanguage != .turkish',service)
        context=read('MagicPaper/StoryEngineBridge/StoryContextBuilder.swift')
        self.assertIn('guard let tag = preferredStoryLanguageTag else { return .turkish }',context)
if __name__=='__main__': unittest.main()
