#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

// 联通风格「中国结」水印
void UCDrawKnot(CGContextRef ctx, CGRect rect, UIColor *color, CGFloat lineScale);

// 卡片底部粉色波浪
void UCDrawWave(CGContextRef ctx, CGRect rect, UIColor *color, CGFloat amp, CGFloat phase);

// 圆角矩形快捷绘制
void UCFillRoundRect(CGContextRef ctx, CGRect rect, CGFloat radius, UIColor *color);

// 渐变背景
void UCDrawBackground(CGContextRef ctx, CGRect rect);

// 底部水墨山峦装饰
void UCDrawMountains(CGContextRef ctx, CGRect rect, UIColor *tint);

NS_ASSUME_NONNULL_END