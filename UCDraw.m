#import <math.h>
#import "UCDraw.h"

void UCFillRoundRect(CGContextRef ctx, CGRect rect, CGFloat radius, UIColor *color) {
    UIBezierPath *p = [UIBezierPath bezierPathWithRoundedRect:rect cornerRadius:radius];
    [color setFill];
    [p fill];
}

// 联通「中国结」：中心环 + 四向环 + 十字带
void UCDrawKnot(CGContextRef ctx, CGRect rect, UIColor *color, CGFloat lineScale) {
    CGFloat s = MIN(rect.size.width, rect.size.height);
    CGPoint c = CGPointMake(CGRectGetMidX(rect), CGRectGetMidY(rect));
    if (s <= 2) return;

    CGFloat lw = s * 0.062 * (lineScale <= 0 ? 1.0 : lineScale);
    CGFloat ringR = s * 0.125;          // 四向环半径
    CGFloat dist = s * 0.245;           // 环心到中心距离
    CGFloat coreR = s * 0.105;          // 中心环半径

    UIBezierPath *rings = [UIBezierPath bezierPath];
    // 中心环
    [rings appendPath:[UIBezierPath bezierPathWithArcCenter:c radius:coreR
                                                  startAngle:0 endAngle:M_PI * 2 clockwise:YES]];
    // 四个方向环
    for (int i = 0; i < 4; i++) {
        CGFloat ang = M_PI_2 * i;
        CGPoint o = CGPointMake(c.x + cos(ang) * dist, c.y + sin(ang) * dist);
        [rings appendPath:[UIBezierPath bezierPathWithArcCenter:o radius:ringR
                                                      startAngle:0 endAngle:M_PI * 2 clockwise:YES]];
    }
    // 十字连接带
    UIBezierPath *cross = [UIBezierPath bezierPath];
    CGFloat arm = dist + ringR;
    [cross moveToPoint:CGPointMake(c.x, c.y - arm)];
    [cross addLineToPoint:CGPointMake(c.x, c.y + arm)];
    [cross moveToPoint:CGPointMake(c.x - arm, c.y)];
    [cross addLineToPoint:CGPointMake(c.x + arm, c.y)];

    // 四个斜向小环（让轮廓更像盘长结）
    UIBezierPath *diag = [UIBezierPath bezierPath];
    for (int i = 0; i < 4; i++) {
        CGFloat ang = M_PI_4 + M_PI_2 * i;
        CGPoint o = CGPointMake(c.x + cos(ang) * dist * 0.62, c.y + sin(ang) * dist * 0.62);
        [diag appendPath:[UIBezierPath bezierPathWithArcCenter:o radius:ringR * 0.52
                                                    startAngle:0 endAngle:M_PI * 2 clockwise:YES]];
    }

    CGContextSaveGState(ctx);
    CGContextSetLineJoin(ctx, kCGLineJoinRound);
    CGContextSetLineCap(ctx, kCGLineCapRound);
    [color setStroke];
    rings.lineWidth = lw;
    [rings stroke];
    cross.lineWidth = lw * 0.92;
    [cross stroke];
    diag.lineWidth = lw * 0.8;
    [diag stroke];
    CGContextRestoreGState(ctx);
}

// 简化水墨山峦 + 楼阁装饰（底部）
void UCDrawMountains(CGContextRef ctx, CGRect rect, UIColor *tint) {
    CGFloat w = rect.size.width, h = rect.size.height;
    CGFloat baseY = CGRectGetMaxY(rect);

    CGContextSaveGState(ctx);
    CGContextClipToRect(ctx, rect);

    // 远山
    UIBezierPath *far = [UIBezierPath bezierPath];
    [far moveToPoint:CGPointMake(0, baseY)];
    [far addLineToPoint:CGPointMake(0, baseY - h * 0.30)];
    [far addCurveToPoint:CGPointMake(w * 0.30, baseY - h * 0.62)
           controlPoint1:CGPointMake(w * 0.08, baseY - h * 0.50)
           controlPoint2:CGPointMake(w * 0.18, baseY - h * 0.70)];
    [far addCurveToPoint:CGPointMake(w * 0.58, baseY - h * 0.34)
           controlPoint1:CGPointMake(w * 0.42, baseY - h * 0.54)
           controlPoint2:CGPointMake(w * 0.48, baseY - h * 0.30)];
    [far addCurveToPoint:CGPointMake(w, baseY - h * 0.50)
           controlPoint1:CGPointMake(w * 0.78, baseY - h * 0.38)
           controlPoint2:CGPointMake(w * 0.90, baseY - h * 0.56)];
    [far addLineToPoint:CGPointMake(w, baseY)];
    [far closePath];
    [[tint colorWithAlphaComponent:0.10] setFill];
    [far fill];

    // 近处水波
    UIBezierPath *near = [UIBezierPath bezierPath];
    [near moveToPoint:CGPointMake(0, baseY)];
    [near addLineToPoint:CGPointMake(0, baseY - h * 0.14)];
    [near addCurveToPoint:CGPointMake(w * 0.50, baseY - h * 0.22)
           controlPoint1:CGPointMake(w * 0.20, baseY - h * 0.30)
           controlPoint2:CGPointMake(w * 0.32, baseY - h * 0.10)];
    [near addCurveToPoint:CGPointMake(w, baseY - h * 0.10)
           controlPoint1:CGPointMake(w * 0.72, baseY - h * 0.32)
           controlPoint2:CGPointMake(w * 0.86, baseY - h * 0.06)];
    [near addLineToPoint:CGPointMake(w, baseY)];
    [near closePath];
    [[tint colorWithAlphaComponent:0.16] setFill];
    [near fill];

    CGContextRestoreGState(ctx);
}

void UCDrawWave(CGContextRef ctx, CGRect rect, UIColor *color, CGFloat amp, CGFloat phase) {
    CGFloat w = rect.size.width, h = rect.size.height;
    CGFloat baseY = CGRectGetMaxY(rect);
    UIBezierPath *p = [UIBezierPath bezierPath];
    [p moveToPoint:CGPointMake(CGRectGetMinX(rect), baseY)];
    CGFloat steps = 24;
    for (int i = 0; i <= steps; i++) {
        CGFloat t = (CGFloat)i / steps;
        CGFloat x = CGRectGetMinX(rect) + w * t;
        CGFloat y = CGRectGetMinY(rect) + h * 0.45 + sin(t * M_PI * 2.0 + phase) * amp;
        if (i == 0) [p moveToPoint:CGPointMake(x, y)];
        else [p addLineToPoint:CGPointMake(x, y)];
    }
    [p addLineToPoint:CGPointMake(CGRectGetMaxX(rect), baseY)];
    [p addLineToPoint:CGPointMake(CGRectGetMinX(rect), baseY)];
    [p closePath];
    [color setFill];
    [p fill];
}

void UCDrawBackground(CGContextRef ctx, CGRect rect) {
    CGContextSaveGState(ctx);
    CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
    CGFloat comps[12] = {
        0.992, 0.949, 0.957, 1.0,   // #FDF2F4
        0.988, 0.918, 0.933, 1.0,   // #FCEAEE
        0.973, 0.855, 0.882, 1.0    // #F8DAE1
    };
    CGFloat locs[3] = {0.0, 0.45, 1.0};
    CGGradientRef g = CGGradientCreateWithColorComponents(space, comps, locs, 3);
    CGContextDrawLinearGradient(ctx, g, CGPointMake(0, 0),
                                CGPointMake(0, CGRectGetMaxY(rect)), 0);
    CGGradientRelease(g);
    CGColorSpaceRelease(space);
    CGContextRestoreGState(ctx);
}