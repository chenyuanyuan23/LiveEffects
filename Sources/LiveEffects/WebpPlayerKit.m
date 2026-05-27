//
//  WebpPlayerKit.m
//  flutter_gift_plugin
//
//  Animated WebP 播放器 (iOS 14+ 原生 ImageIO/CGImageSource).
//
//  之前用 YYImage/YYAnimatedImageView, 但 YYImage 多年未更新且不支持 SPM, 改为
//  iOS 原生 CGImageSource 抽帧 + UIImageView.animationImages 播放, 摆脱第三方依赖.
//

#import "WebpPlayerKit.h"
#import <ImageIO/ImageIO.h>
#import <MobileCoreServices/MobileCoreServices.h>

#pragma mark - WebP 解码 helpers

/// 从 CGImageSource 抽取所有动画帧 + 累计时长 (秒).
/// 用 kCGImagePropertyWebPDictionary 读 per-frame delay; 兼容 GIF 数据则用 GIF dict.
static void WebpDecode(CGImageSourceRef source,
                       NSMutableArray<UIImage *> *outFrames,
                       NSTimeInterval *outDuration) {
    size_t count = CGImageSourceGetCount(source);
    NSTimeInterval total = 0;
    for (size_t i = 0; i < count; i++) {
        CGImageRef cg = CGImageSourceCreateImageAtIndex(source, i, NULL);
        if (!cg) continue;
        [outFrames addObject:[UIImage imageWithCGImage:cg]];
        CGImageRelease(cg);

        NSDictionary *props =
            (__bridge_transfer NSDictionary *)CGImageSourceCopyPropertiesAtIndex(source, i, NULL);
        NSDictionary *webp = props[(__bridge NSString *)kCGImagePropertyWebPDictionary];
        NSDictionary *gif = props[(__bridge NSString *)kCGImagePropertyGIFDictionary];
        NSDictionary *frameDict = webp ?: gif;
        NSNumber *delay = frameDict[(__bridge NSString *)kCGImagePropertyWebPUnclampedDelayTime]
                       ?: frameDict[(__bridge NSString *)kCGImagePropertyWebPDelayTime]
                       ?: frameDict[(__bridge NSString *)kCGImagePropertyGIFUnclampedDelayTime]
                       ?: frameDict[(__bridge NSString *)kCGImagePropertyGIFDelayTime];
        total += delay ? delay.doubleValue : (1.0 / 24.0); // fallback ~24fps
    }
    if (outDuration) *outDuration = total;
}

#pragma mark - 播放器

@implementation WebpPlayerKit {
    UIView *_parent;
    NSMutableDictionary<NSNumber *, PlayerPair *> *_palyerPairs;
    /// 每个 tag 对应的完成检测 timer; UIImageView animation 没有 KVO 进度,
    /// 用 timer 等 `loops * duration` 触发完成回调.
    NSMutableDictionary<NSNumber *, NSTimer *> *_completionTimers;
    int _seedID_svgaPlayer;
}

- (id)init:(UIView *)parent {
    if (self = [super init]) {
        _palyerPairs = [NSMutableDictionary dictionary];
        _completionTimers = [NSMutableDictionary dictionary];
        _parent = parent;
    }
    return self;
}

- (NSNumber *)play:(NSString *)filename
             loops:(int)loops
        fullScreen:(bool)fullScreen
   completionBlock:(playerCompletionBlock)completionBlock {
    NSNumber *tagID = @(++_seedID_svgaPlayer);

    NSURL *url = [NSURL fileURLWithPath:filename];
    CGImageSourceRef source = CGImageSourceCreateWithURL((__bridge CFURLRef)url, NULL);
    if (!source) {
        if (completionBlock) completionBlock(tagID);
        return tagID;
    }

    NSMutableArray<UIImage *> *frames = [NSMutableArray array];
    NSTimeInterval duration = 0;
    WebpDecode(source, frames, &duration);
    CFRelease(source);

    if (frames.count == 0 || duration <= 0) {
        if (completionBlock) completionBlock(tagID);
        return tagID;
    }

    UIImageView *player = [[UIImageView alloc] initWithFrame:kScreenFrame];
    player.backgroundColor = [UIColor clearColor];
    player.userInteractionEnabled = NO;
    player.contentMode =
        fullScreen ? UIViewContentModeScaleAspectFill : UIViewContentModeScaleAspectFit;
    player.animationImages = frames;
    player.animationDuration = duration;
    // 原 YYImage 用 animationRepeatCount = loops-1 (loops 实际播放次数);
    // UIImageView animationRepeatCount: 0=无限, N=播放 N 次.
    player.animationRepeatCount = loops;

    [_parent addSubview:player];
    [player startAnimating];

    PlayerPair *pp =
        [[PlayerPair alloc] init:filename player:player block:completionBlock];
    [_palyerPairs setObject:pp forKey:tagID];

    // 用 timer 在动画自然结束时触发完成回调 + 自动清理.
    // loops=0 (无限循环) 不设置完成 timer, 等业务侧 stopWebp.
    if (loops > 0) {
        NSTimeInterval totalTime = duration * loops;
        __weak typeof(self) weakSelf = self;
        NSTimer *t = [NSTimer scheduledTimerWithTimeInterval:totalTime
                                                     repeats:NO
                                                       block:^(NSTimer *_Nonnull tt) {
            __strong typeof(self) strongSelf = weakSelf;
            if (!strongSelf) return;
            PlayerPair *pair = [strongSelf->_palyerPairs objectForKey:tagID];
            if (pair && pair.completionBlock) pair.completionBlock(tagID);
            [strongSelf stopWebp:tagID];
        }];
        [_completionTimers setObject:t forKey:tagID];
    }

    return tagID;
}

- (void)stopWebp:(NSNumber *)tag {
    PlayerPair *pp = [_palyerPairs objectForKey:tag];
    if (pp) {
        UIImageView *player = pp.player;
        if ([player isKindOfClass:[UIImageView class]]) {
            [player stopAnimating];
            [player removeFromSuperview];
        }
    }
    NSTimer *t = [_completionTimers objectForKey:tag];
    [t invalidate];
    [_completionTimers removeObjectForKey:tag];
    [_palyerPairs removeObjectForKey:tag];
}

- (void)stop {
    NSArray *keys = [_palyerPairs allKeys];
    for (NSNumber *tagID in keys) {
        [self stopWebp:tagID];
    }
}

- (void)dealloc {
    NSMutableArray *players = [NSMutableArray array];
    for (NSNumber *tagID in [_palyerPairs allKeys]) {
        PlayerPair *pp = _palyerPairs[tagID];
        if ([pp.player isKindOfClass:[UIImageView class]]) {
            [(UIImageView *)pp.player stopAnimating];
            [players addObject:pp.player];
        }
    }
    for (NSTimer *t in _completionTimers.allValues) [t invalidate];
    [_completionTimers removeAllObjects];
    [_palyerPairs removeAllObjects];
    if (players.count > 0) {
        dispatch_async(dispatch_get_main_queue(), ^{
            for (UIView *p in players) [p removeFromSuperview];
        });
    }
}

@end
