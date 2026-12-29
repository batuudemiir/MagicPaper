"""Static guards for accessibility regressions (device tests remain separate)."""
import pathlib, unittest, json, re
ROOT=pathlib.Path(__file__).resolve().parents[2]
def source(p): return (ROOT/p).read_text()
class Wave2(unittest.TestCase):
    def test_accessible_carousel(self):
        # Öne çıkanlar 26 Aralık 2026'da tepe sahnesine geçti: kitaplar kendiliğinden hiç geçmez,
        # VoiceOver sahneyi atlar ve masalı altındaki noktalardan değiştirir.
        scene=source('MagicPaper/Screens/Gunluk/FeaturedBooksScene.swift')
        page=source('MagicPaper/Screens/Gunluk/GunlukView.swift')
        for auto in ('Timer','Task.sleep','TimelineView','repeatForever'):
            self.assertNotIn(auto,scene)
        self.assertIn('.accessibilityHidden(true)',scene)
        words=page.split('func featuredWords')[1].split('// MARK:')[0]
        self.assertIn('.accessibilityAdjustableAction',words)
        self.assertIn('.accessibilityValue(',words)
        self.assertIn('title: slide.tale.title',words)
        for text in (scene,words):
            self.assertNotIn('.dynamicTypeSize(',text)
    def test_parent_overlay_excludes_avatar_picker(self):
        s=source('MagicPaper/ContentView.swift')
        self.assertIn('if !app.router.isParentMode,',s)
    def test_kid_header_adapts(self):
        s=source('MagicPaper/DesignSystem/Pastel/MPNavigationChrome.swift').split('struct MPKidTabHeader')[1].split('extension MPKidTabHeader')[0]
        self.assertIn('dynamicTypeSize.isAccessibilitySize',s)
        self.assertIn('VStackLayout',s)
    def test_reader_theme_contrast(self):
        palette=source('MagicPaper/DesignSystem/MPTheme.swift')
        def rgb(key):
            if key.startswith('reader'):
                asset=json.loads(source(f'MagicPaper/Assets.xcassets/Colors/{key}.colorset/Contents.json'))
                for entry in asset['colors']:
                    if 'appearances' in entry: continue
                    v=entry['color']['components']
                    return [float(v[n]) for n in ('red','green','blue')]
            h=re.search(r'\b'+key+r'\s*= Color\(hex: 0x([0-9A-Fa-f]{6})',palette).group(1)
            return [int(h[i:i+2],16)/255 for i in (0,2,4)]
        def lum(v):
            return sum(w*(x/12.92 if x<=.04045 else ((x+.055)/1.055)**2.4)
                       for w,x in zip((.2126,.7152,.0722),v))
        day=['readerDayText','readerDaySecondary','readerDayHeroName']
        for bg, inks in [('kagit0',day),('krem100',day),
                         ('readerSepiaBackground',['readerSepiaText','readerSepiaSecondary','readerSepiaHeroName']),
                         ('aksam700',['aksam25','aksam200','aksam300']),
                         ('readerNightBackground',['readerNightText','readerNightSecondary','readerNightHeroName'])]:
            for ink in inks:
                a,b=sorted([lum(rgb(bg)),lum(rgb(ink))])
                self.assertGreaterEqual((b+.05)/(a+.05),4.5,(bg,ink))
if __name__=='__main__': unittest.main()
