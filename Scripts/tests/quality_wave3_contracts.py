import pathlib, unittest
ROOT=pathlib.Path(__file__).resolve().parents[2]
def source(p): return (ROOT/p).read_text()
class Wave3(unittest.TestCase):
    def test_reader_cache_cost(self):
        s=source('MagicPaper/Screens/StoryReader/ReaderImageLoader.swift')
        self.assertIn('cache.totalCostLimit',s)
        self.assertIn('bytesPerRow',s)
        self.assertIn('cost:',s)
    def test_library_reuses_date_formatter(self):
        s=source('MagicPaper/Screens/Library/LibraryShelfModel.swift')
        self.assertIn('labelFormatter',s)
        self.assertIn('items.lazy.filter',s)
    def test_home_only_builds_resumable_books(self):
        s=source('MagicPaper/Views/HomeView.swift').split('private func refreshHalfRead()')[1].split('// MARK:',1)[0]
        self.assertIn('MPContinueReading.isResumable',s)
        self.assertIn('if items != halfRead',s)
    def test_horizontal_shelf_is_lazy(self):
        s=source('MagicPaper/Screens/Gunluk/GunlukComponents.swift').split('struct GunlukRow')[1].split('\n}',1)[0]
        self.assertIn('LazyHStack',s)
    def test_original_cover_cache_bounded(self):
        s=source('MagicPaper/Screens/Gunluk/Model/OriginalTales.swift')
        if 'static func image(named' in s:
            self.assertIn('totalCostLimit',s)
            self.assertIn('cost:',s)
        else:
            loader=source('MagicPaper/Screens/StoryReader/ReaderImageLoader.swift')
            branch=loader.split('if fileName.hasPrefix(OriginalCovers.prefix)')[1].split('// Explicit namespace')[0]
            self.assertIn('store(thumbnail, key: key)',branch)
            self.assertIn('cache.totalCostLimit',loader)
            self.assertIn('cost: cg.bytesPerRow * cg.height',loader)
            self.assertIn('ReaderImageLoader.shared.image(named: asset',source('MagicPaper/Screens/Gunluk/GunlukComponents.swift'))
if __name__=='__main__': unittest.main()
