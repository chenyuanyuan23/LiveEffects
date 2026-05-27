//
//  VapPlayerKit.h
//  LiveEffects
//
//  VAP (Video Animation Player, by Tencent) 播放器封装.
//  - 跟 SvgaPlayerKit / WebpPlayerKit 一致的接口形态 (init + play + stopVap: + stop)
//  - 用 chenyuanyuan23/QGVAPlayer fork 的 QGVAPWrapView 作底层渲染
//  - 内部代理 VAPWrapViewDelegate 完成事件转 playerCompletionBlock
//

#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "PlayerCompleteBlock.h"

NS_ASSUME_NONNULL_BEGIN

@interface VapPlayerKit : NSObject

- (id)init:(UIView *)parent;

/// 播放 VAP 视频
/// @param filename     本地文件绝对路径
/// @param loops        循环次数; QGVAPWrapView 的 repeatCount: 0 表示播 1 次, N 表示重复 N 次额外播放, 这里 loops>0 映射到 repeatCount = loops-1, loops=0 视为无限
/// @param fullScreen   YES = AspectFill, NO = AspectFit
/// @param completionBlock 自然结束/被 stop 时回调 tagID
- (NSNumber *)play:(NSString *)filename
             loops:(int)loops
        fullScreen:(bool)fullScreen
   completionBlock:(playerCompletionBlock)completionBlock;

- (void)stopVap:(NSNumber *)tag;
- (void)stop;

@end

NS_ASSUME_NONNULL_END
