#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface UCGrab : NSObject

+ (instancetype)shared;

// 跳转调试日志（会写进 dump）
void UCLogLine(NSString *line);

// 抓到的数据（nil 表示没抓到）
@property (nonatomic, copy, nullable) NSString *fee;      // 剩余话费数字，如 49.70
@property (nonatomic, copy, nullable) NSString *feeUnit;  // 元
@property (nonatomic, copy, nullable) NSString *flow;     // 剩余流量数字
@property (nonatomic, copy, nullable) NSString *flowUnit; // GB / MB
@property (nonatomic, copy, nullable) NSString *voice;    // 剩余语音数字
@property (nonatomic, copy, nullable) NSString *voiceUnit;// 分钟
@property (nonatomic, copy, nullable) NSString *phone;    // 手机号（已打码）
@property (nonatomic, copy, nullable) NSString *cloud;    // 云盘余量

// 只在主线程调用
- (void)refresh;

// 生成完整诊断文本
- (NSString *)dumpString;
// 写文件，返回写入成功的路径数组
- (NSArray<NSString *> *)writeDump;

@end

NS_ASSUME_NONNULL_END