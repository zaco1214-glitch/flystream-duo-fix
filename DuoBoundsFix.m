#import <UIKit/UIKit.h>
#import <objc/runtime.h>

static BOOL gInBoundsHook = NO;

static CGRect (*orig_bounds)(id, SEL);

static CGRect swizzled_bounds(UIScreen *self, SEL _cmd) {
    CGRect orig = orig_bounds(self, _cmd);

    if (gInBoundsHook || self != [UIScreen mainScreen] || ![NSThread isMainThread]) {
        return orig;
    }

    gInBoundsHook = YES;
    CGRect result = orig;

    UIApplication *app = [UIApplication sharedApplication];
    if (app) {
        UIWindowScene *targetScene = nil;
        for (UIScene *scene in app.connectedScenes) {
            if ([scene isKindOfClass:[UIWindowScene class]]) {
                UIWindowScene *ws = (UIWindowScene *)scene;
                if (ws.activationState == UISceneActivationStateForegroundActive) {
                    targetScene = ws;
                    break;
                }
                if (!targetScene) {
                    targetScene = ws;
                }
            }
        }

        if (targetScene) {
            CGRect winBounds = CGRectZero;
            for (UIWindow *w in targetScene.windows) {
                if (w.isKeyWindow && w.bounds.size.width > 100 && w.bounds.size.height > 100) {
                    winBounds = w.bounds;
                    break;
                }
            }
            if (CGRectIsEmpty(winBounds)) {
                winBounds = targetScene.coordinateSpace.bounds;
            }
            if (winBounds.size.width > 100 && winBounds.size.height > 100) {
                result = CGRectMake(0, 0, winBounds.size.width, winBounds.size.height);
            }
        }
    }

    gInBoundsHook = NO;
    return result;
}

__attribute__((constructor))
static void initDuoBoundsFix(void) {
    Method m = class_getInstanceMethod([UIScreen class], @selector(bounds));
    if (m) {
        orig_bounds = (CGRect (*)(id, SEL))method_getImplementation(m);
        method_setImplementation(m, (IMP)swizzled_bounds);
    }
}
