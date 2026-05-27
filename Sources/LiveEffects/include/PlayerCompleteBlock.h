
#import <Foundation/Foundation.h>
#import <sys/types.h>
#import <sys/sysctl.h>
#import <UIKit/UIKit.h>
#import <mach/mach.h>


NS_ASSUME_NONNULL_BEGIN

// 屏幕frame,bounds,size,scale
#define kScreenFrame            [UIScreen mainScreen].bounds
#define kScreenBounds           [UIScreen mainScreen].bounds
#define kScreenSize             [UIScreen mainScreen].bounds.size
#define kScreenScale            [UIScreen mainScreen].scale
#define kScreenW                [[UIScreen mainScreen] bounds].size.width
#define kScreenH                [[UIScreen mainScreen] bounds].size.height


//播放完成回调
typedef void(^ playerCompletionBlock)(NSNumber*_Nullable);


//svga播放实体
@interface PlayerPair:NSObject
@property (nonatomic, strong) NSString *filename;
@property (nonatomic, strong) id _Nullable player;
@property (nonatomic, strong) playerCompletionBlock completionBlock;
-(id)init:(NSString*)fn player:(id _Nullable)player block:(playerCompletionBlock)block;
@end


NS_ASSUME_NONNULL_END

