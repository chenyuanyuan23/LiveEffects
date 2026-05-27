//
//  VapPlayerKit.m
//  LiveEffects
//
//  实现思路:
//  - 一个 tag 一个 QGVAPWrapView, 互不干扰, 跟 SvgaPlayerKit 同款 PlayerPair 字典
//  - QGVAPWrapView 的 VAPWrapViewDelegate 回调 viewDidFinish/viewDidStop 都转成 completionBlock
//  - 错误 (viewDidFailPlayMP4) 也算完成, 上层只关心结束这个事件; 错误日志另行打印
//

#import "VapPlayerKit.h"
#import "QGVAPWrapView.h"
#import "UIView+VAP.h"

@interface VapPlayerKit () <VAPWrapViewDelegate>
@end

@implementation VapPlayerKit {
    UIView *_parent;
    NSMutableDictionary<NSNumber *, PlayerPair *> *_playerPairs;
    /// QGVAPWrapView 到 tag 的反向查找, delegate 回调里能找到对应播放
    NSMapTable<QGVAPWrapView *, NSNumber *> *_tagsByView;
    int _seedID;
}

- (id)init:(UIView *)parent {
    if (self = [super init]) {
        _parent = parent;
        _playerPairs = [NSMutableDictionary dictionary];
        _tagsByView = [NSMapTable weakToStrongObjectsMapTable];
    }
    return self;
}

- (NSNumber *)play:(NSString *)filename
             loops:(int)loops
        fullScreen:(bool)fullScreen
   completionBlock:(playerCompletionBlock)completionBlock {
    NSNumber *tagID = @(++_seedID);

    QGVAPWrapView *wrapView = [[QGVAPWrapView alloc] initWithFrame:kScreenFrame];
    wrapView.contentMode = fullScreen ? QGVAPWrapViewContentModeAspectFill
                                       : QGVAPWrapViewContentModeAspectFit;

    PlayerPair *pp = [[PlayerPair alloc] init:filename player:wrapView block:completionBlock];
    [_playerPairs setObject:pp forKey:tagID];
    [_tagsByView setObject:tagID forKey:wrapView];

    [_parent addSubview:wrapView];

    // QGVAPWrapView 的 repeatCount 语义: 0 = 播一次, N = 额外重复 N 次 (总 N+1 次).
    // 这里 loops 含义改成 "总播放次数", loops <= 0 视为无限循环.
    NSInteger repeatCount = (loops <= 0) ? -1 : (loops - 1);
    [wrapView playHWDMP4:filename repeatCount:repeatCount delegate:self];

    return tagID;
}

- (void)stopVap:(NSNumber *)tag {
    PlayerPair *pp = [_playerPairs objectForKey:tag];
    if (pp.player && [pp.player isKindOfClass:[QGVAPWrapView class]]) {
        QGVAPWrapView *wv = (QGVAPWrapView *)pp.player;
        [wv stopHWDMP4];
        [wv removeFromSuperview];
        [_tagsByView removeObjectForKey:wv];
    }
    [_playerPairs removeObjectForKey:tag];
}

- (void)stop {
    NSArray *keys = [_playerPairs allKeys];
    for (NSNumber *tagID in keys) {
        [self stopVap:tagID];
    }
}

#pragma mark - VAPWrapViewDelegate

- (void)vapWrap_viewDidStartPlayMP4:(VAPView *)container {
    // no-op
}

- (void)vapWrap_viewDidFailPlayMP4:(NSError *)error {
    NSLog(@"[VapPlayerKit] play failed: %@", error);
    // 播放失败 = 直接当完成; 但 delegate 不带 view 入参, 没法定位是哪个 tag.
    // QGVAPWrapView 失败后通常自身已停止, 这里靠 viewDidStop/Finish 兜底.
}

- (void)vapWrap_viewDidStopPlayMP4:(NSInteger)lastFrameIndex view:(VAPView *)container {
    [self finishAndCleanup:container];
}

- (void)vapWrap_viewDidFinishPlayMP4:(NSInteger)totalFrameCount view:(VAPView *)container {
    [self finishAndCleanup:container];
}

/// VAP 自然结束 / 主动停止后的统一收尾:
/// - 取该 view 对应 tag
/// - 触发 completionBlock(tag)
/// - 清理 wrapView 视图层级 + 字典
- (void)finishAndCleanup:(VAPView *)container {
    if (![container isKindOfClass:[QGVAPWrapView class]]) return;
    QGVAPWrapView *wv = (QGVAPWrapView *)container;
    NSNumber *tagID = [_tagsByView objectForKey:wv];
    if (!tagID) return;

    PlayerPair *pp = [_playerPairs objectForKey:tagID];
    __weak typeof(self) weakSelf = self;
    dispatch_async(dispatch_get_main_queue(), ^{
        __strong typeof(self) strongSelf = weakSelf;
        if (!strongSelf) return;
        [wv stopHWDMP4];
        if (wv.superview) [wv removeFromSuperview];
        if (pp.completionBlock) pp.completionBlock(tagID);
        [strongSelf->_tagsByView removeObjectForKey:wv];
        [strongSelf->_playerPairs removeObjectForKey:tagID];
    });
}

- (void)dealloc {
    NSArray *keys = [_playerPairs allKeys];
    NSMutableArray *views = [NSMutableArray array];
    for (NSNumber *tagID in keys) {
        PlayerPair *pp = _playerPairs[tagID];
        if ([pp.player isKindOfClass:[QGVAPWrapView class]]) {
            [(QGVAPWrapView *)pp.player stopHWDMP4];
            [views addObject:pp.player];
        }
    }
    [_playerPairs removeAllObjects];
    [_tagsByView removeAllObjects];
    if (views.count > 0) {
        dispatch_async(dispatch_get_main_queue(), ^{
            for (UIView *v in views) [v removeFromSuperview];
        });
    }
}

@end
