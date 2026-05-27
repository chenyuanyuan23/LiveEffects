//
//  SvgaPlayerKit.h
//  flutter_svga
//
//  Created by xxx on 2020/9/30.
//

#import <Foundation/Foundation.h>
#import <sys/types.h>
#import <sys/sysctl.h>
#import <UIKit/UIKit.h>
#import <mach/mach.h>
#import "SVGAPlayer.h"
#import "PlayerCompleteBlock.h"

NS_ASSUME_NONNULL_BEGIN

@interface SvgaPlayerKit : NSObject <SVGAPlayerDelegate>


-(id)init:(UIView*) parent;

//开始播放
-(NSNumber*)playSvga:(NSString*)filename waterMaskName:(NSString*)waterMaskName loops:(int)loops fullScreen:(bool)fullScreen completionBlock:(playerCompletionBlock)completionBlock;

// 关闭指定svga播放器
-(void)stopSvga:(NSNumber*)tag;

//关闭全部
- (void)stop ;

@end

NS_ASSUME_NONNULL_END
