#import "PlayerCompleteBlock.h"

@implementation PlayerPair
// 初始化一下播放器信息
-(id)init:(NSString*)fn player:(id)player block:(playerCompletionBlock)block
{
    if (self = [super init])
    {
        self.filename = fn;
        self.player = player;
        self.completionBlock = block;
    }
    return self;
}
@end
