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
            UIWindow *keyWin = nil;
            for (UIWindow *w in targetScene.windows) {
                if (w.isKeyWindow && w.bounds.size.width > 100 && w.bounds.size.height > 100) {
                    keyWin = w;
                    break;
                }
            }
            if (!keyWin) {
                for (UIWindow *w in targetScene.windows) {
                    if (w.bounds.size.width > 100 && w.bounds.size.height > 100) {
                        keyWin = w;
                        break;
                    }
                }
            }

            if (keyWin) {
                UIEdgeInsets winInsets = keyWin.safeAreaInsets;
                UIEdgeInsets vcInsets = UIEdgeInsetsZero;
                if (keyWin.rootViewController && keyWin.rootViewController.isViewLoaded) {
                    vcInsets = keyWin.rootViewController.view.safeAreaInsets;
                }

                CGFloat leftInset = MAX(winInsets.left, vcInsets.left);
                CGFloat rightInset = MAX(winInsets.right, vcInsets.right);
                CGFloat usableWidth = keyWin.bounds.size.width - leftInset - rightInset;

                if (usableWidth > 200) {
                    result = CGRectMake(0, 0, usableWidth, keyWin.bounds.size.height);
                }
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
