//
//  WebpPlayerKit.h
//  flutter_gift_plugin
//
//  Animated WebP 播放器 (iOS 14+ 用原生 ImageIO/CGImageSource 解析, 摆脱 YYImage 依赖).
//

#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "PlayerCompleteBlock.h"

NS_ASSUME_NONNULL_BEGIN

@interface WebpPlayerKit : NSObject

- (id)init:(UIView *)parent;

- (NSNumber *)play:(NSString *)filename
             loops:(int)loops
        fullScreen:(bool)fullScreen
   completionBlock:(playerCompletionBlock)completionBlock;

- (void)stop;
- (void)stopWebp:(NSNumber *)tag;

@end

NS_ASSUME_NONNULL_END
