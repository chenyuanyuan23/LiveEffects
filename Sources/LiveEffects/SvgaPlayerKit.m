//
//  SvgaPlayerKit.m
//  SVGAPlayer
//
//  Created by xxx on 2020/9/30.
//

#import <CoreGraphics/CoreGraphics.h>

#import <Foundation/Foundation.h>
#import <sys/types.h>
#import <sys/sysctl.h>
#import <UIKit/UIKit.h>
#import <mach/mach.h>

#import "SVGAPlayer.h"
#import "SVGAParser.h"
#import "SvgaPlayerKit.h"


// 礼物列表
//static NSMutableDictionary* videoItemListe;

//播放结束
#define PLAYER_END 0
//开始播放未完成
#define PLAYER_START 1
//播放中
#define PLAYER_GO 2


@implementation SvgaPlayerKit
{
    UIView *_parent;
    
    //svga正在播放的所有播放器
    NSMutableDictionary* _palyerPairs;
    
    //svga播放器种子id
    int _seedID_svgaPlayer;
}

-(id)init:(UIView*) parent
{
    if (self = [super init])
    {
        _palyerPairs = [[NSMutableDictionary alloc]init];
        _parent = parent;
    }
    return self;
}

// 播放svga对象
-(void)playerVideoItem:(SVGAVideoEntity * _Nullable)videoItem
         waterMaskName:(NSString*)waterMaskName
                player:(SVGAPlayer*)player
{
    if (videoItem != nil) {
//        player.backgroundColor = UIColor.yellowColor;
        [_parent addSubview:player];
       //去水印
       player.videoItem = videoItem;
       if (waterMaskName && (id)waterMaskName != [NSNull null])
       {
           NSArray<NSString *> *arr = [waterMaskName componentsSeparatedByString:@","];
           for (int i=0; i<[arr count]; i++) {
               [player setHidden:YES forKey:arr[i]];
           }
       }
       //设置播放动画
       [player startAnimation];
   }
}



//播放流地址
- (NSNumber*)playSvga:(NSString*)filename
   waterMaskName:(NSString*)waterMaskName
           loops:(int)loops
      fullScreen:(bool)fullScreen
 completionBlock:(playerCompletionBlock)completionBlock
{
    NSNumber *tagID = [NSNumber numberWithInt:++_seedID_svgaPlayer];
    
    //把信息holde下来
    PlayerPair *pp = [[PlayerPair alloc]init:filename player:nil block:completionBlock];
        
    //SVGA解析器
    SVGAParser *parser = [[SVGAParser alloc] init];
    
    __weak typeof(self) weakSelf = self;
    [parser parseWithURL:[NSURL fileURLWithPath:filename] completionBlock:^(SVGAVideoEntity * _Nullable videoItem) {
        __strong typeof(self) strongSelf = weakSelf;
        if (!strongSelf)  return;
        
        SVGAPlayer *player = [[SVGAPlayer alloc] initWithFrame:kScreenFrame];
        [player setLoops:loops];
        player.contentMode = fullScreen ? UIViewContentModeScaleAspectFill :UIViewContentModeScaleAspectFit;
        player.userInteractionEnabled = NO;
        player.clearsAfterStop = YES;
        player.delegate = self;
        player.fillMode=@"Forward";     //停留在最后一帧
        
        pp.player = player;
        [strongSelf->_palyerPairs setObject:pp forKey:tagID];
        
        //播放吧
        [strongSelf playerVideoItem:videoItem waterMaskName:waterMaskName player:player];
    } failureBlock:^(NSError * _Nonnull error){
        __strong typeof(self) strongSelf = weakSelf;
        if (!strongSelf) {
            return;
        }
        NSLog(@"播放失败:%@",error);
    }];
    return tagID;
}

-(void)stopSvga:(NSNumber*)tag
{
    __weak typeof(self) weakSelf = self;
    dispatch_async(dispatch_get_main_queue(), ^{
        __strong typeof(self) strongSelf = weakSelf;
        if (!strongSelf)  return;
        
        PlayerPair *pp = [strongSelf->_palyerPairs objectForKey:tag];
        if (pp) {
            SVGAPlayer *player = pp.player;
            if (!player) {
                return;
            }
            [player stopAnimation];

            // 加入缓存
            [player removeFromSuperview];

            player.delegate = NULL;
            //从内容里面移除
            [strongSelf->_palyerPairs removeObjectForKey:tag];
        }
    });
}

//关闭播放器
- (void)stop {
    NSArray * keys = [_palyerPairs allKeys];
    for (NSNumber* tagID in keys) {
        [self stopSvga:tagID];
    }
}

- (void)svgaPlayerDidFinishedAnimation:(SVGAPlayer *)player{
    NSArray * keys = [_palyerPairs allKeys];
    for (NSNumber* tagID in keys) {
        PlayerPair *pp = [_palyerPairs objectForKey:tagID];
        // 完成执行回调
        if (pp.player == player) {
            pp.completionBlock(tagID);
            //防止泄漏,先停掉再说
            [self stopSvga:tagID];
            break;
        }
    }
}

- (void)svgaPlayerDidAnimatedToFrame:(NSInteger)frame{
    // NSLog(@"svgaPlayerDidAnimatedToFrame");
}

- (void)svgaPlayerDidAnimatedToPercentage:(CGFloat)percentage{
    // NSLog(@"svgaPlayerDidAnimatedToPercentage");
}

- (void)dealloc {
    NSMutableArray *players = [NSMutableArray array];
    for (NSNumber *tagID in [_palyerPairs allKeys]) {
        PlayerPair *pp = [_palyerPairs objectForKey:tagID];
        if (pp.player) {
            SVGAPlayer *player = (SVGAPlayer *)pp.player;
            [player stopAnimation];
            player.delegate = nil;
            [players addObject:player];
        }
    }
    [_palyerPairs removeAllObjects];
    if (players.count > 0) {
        dispatch_async(dispatch_get_main_queue(), ^{
            for (SVGAPlayer *p in players) {
                [p removeFromSuperview];
            }
        });
    }
}
@end
