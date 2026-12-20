#import <Foundation/Foundation.h>
NS_ASSUME_NONNULL_BEGIN
@interface YTGrid : NSObject
- (nullable instancetype)initWithDataPath:(NSString *)path phrases:(nullable NSString *)phrases;
@property(readonly) NSString *text;
@property(readonly) NSString *reading;
@property(readonly) NSArray<NSString *> *choices;
- (BOOL)typeKey:(uint8_t)key;
- (BOOL)finish;
- (BOOL)selectIndex:(NSInteger)index;
- (void)erase;
- (void)reset;
@end
@interface YTConverter : NSObject
- (nullable instancetype)initWithFolder:(NSString *)folder;
- (NSString *)simplify:(NSString *)text;
@end
NS_ASSUME_NONNULL_END
