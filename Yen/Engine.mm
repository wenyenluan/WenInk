#import <TargetConditionals.h>
#if TARGET_OS_OSX
#import <AppKit/AppKit.h>
#endif
#import "Engine.h"
#include "Mandarin/Mandarin.h"
#include "McBopomofoLM.h"
#include "gramambular2/reading_grid.h"
#include "MarisaDict.hpp"
#include "TextDict.hpp"
#include "MaxMatchSegmentation.hpp"
#include "Converter.hpp"
#include "ConversionChain.hpp"
#include "Conversion.hpp"
#include "DictGroup.hpp"

using namespace Formosa::Mandarin;
using Formosa::Gramambular2::ReadingGrid;
static NSString *stringFrom(const std::string &s) {
    return [NSString stringWithUTF8String:s.c_str()] ?: @"";
}

@implementation YTGrid {
    std::unique_ptr<ReadingGrid> grid;
    std::unique_ptr<BopomofoReadingBuffer> buffer;
    std::vector<ReadingGrid::Candidate> candidates;
    std::string userData;
}
- (instancetype)initWithDataPath:(NSString *)path phrases:(NSString *)phrases {
    if ((self = [super init])) {
        auto model = std::make_shared<McBopomofo::McBopomofoLM>();
        model->loadLanguageModel(path.fileSystemRepresentation);
        if (!model->isDataModelLoaded()) return nil;
        if (phrases.length) {
            userData = phrases.UTF8String;
            model->loadUserPhrases(userData.data(), userData.size());
        }
        grid = std::make_unique<ReadingGrid>(model);
        buffer = std::make_unique<BopomofoReadingBuffer>(BopomofoKeyboardLayout::StandardLayout());
    }
    return self;
}
- (NSString *)reading { return stringFrom(buffer->composedString()); }
- (NSString *)text {
    std::string result;
    for (auto &part : grid->walk().valuesAsStrings()) result += part;
    return stringFrom(result);
}
- (BOOL)finish {
    if (buffer->isEmpty()) return YES;
    if (buffer->hasToneMarkerOnly() || !grid->insertReading(buffer->composedString())) return NO;
    buffer->clear();
    return YES;
}
- (BOOL)typeKey:(uint8_t)key {
    auto old = *buffer;
    if (!buffer->combineKey(key)) return NO;
    if (buffer->hasToneMarker() && ![self finish]) {
        *buffer = old;
#if TARGET_OS_OSX
        NSBeep();
#endif
    }
    return YES;
}
- (NSArray<NSString *> *)choices {
    NSMutableArray *list = [NSMutableArray array];
    if (grid->length()) {
        candidates = grid->candidatesAt(grid->length()-1);
        for (const auto &entry : candidates) [list addObject:stringFrom(entry.value)];
    }
    return list;
}
- (BOOL)selectIndex:(NSInteger)i {
    return grid->length() && i >= 0 && (size_t)i < candidates.size() &&
        grid->overrideCandidate(grid->length()-1, candidates[i]);
}
- (void)erase {
    if (buffer->isEmpty()) grid->deleteReadingBeforeCursor();
    else buffer->backspace();
    candidates.clear();
}
- (void)reset {
    grid->clear();
    buffer->clear();
    candidates.clear();
}
@end

// Mirror OpenCC t2s.json with bundled dictionaries and no configuration search.
@implementation YTConverter {
    std::unique_ptr<opencc::Converter> converter;
    std::unique_ptr<opencc::Conversion> variants;
}
- (instancetype)initWithFolder:(NSString *)folder {
    using namespace opencc;
    if ((self = [super init])) {
        try {
            auto load = [&](NSString *file) {
                return SerializableDict::NewFromFile<MarisaDict>(
                    [folder stringByAppendingPathComponent:file].fileSystemRepresentation);
            };
            auto path = [folder stringByAppendingPathComponent:@"wenink_variants.txt"];
            variants = std::make_unique<Conversion>(
                SerializableDict::NewFromFile<TextDict>(path.fileSystemRepresentation));
            auto phrases = load(@"TSPhrases.ocd2");
            auto group = std::make_shared<DictGroup>(std::list<DictPtr>{phrases, load(@"TSCharacters.ocd2")});
            auto chain = std::make_shared<ConversionChain>(
                std::list<ConversionPtr>{std::make_shared<Conversion>(group)});
            converter = std::make_unique<Converter>("t2s",
                std::make_shared<MaxMatchSegmentation>(phrases), chain);
        } catch (...) { return nil; }
    }
    return self;
}
- (NSString *)simplify:(NSString *)text {
    try {
        // Normalize Taiwan variants before OpenCC segments the simplified output.
        const char *source = text.UTF8String;
        NSString *result = stringFrom([text containsString:@"著"]
            ? converter->Convert(variants->Convert(source)) : converter->Convert(source));
        return result.length ? result : text;
    } catch (...) { return text; }
}
@end
