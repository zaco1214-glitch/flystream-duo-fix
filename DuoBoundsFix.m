#import <UIKit/UIKit.h>
#import <objc/runtime.h>

static UIEdgeInsets (*orig_safeAreaInsets)(id, SEL);

static UIEdgeInsets swizzled_safeAreaInsets(UIView *self, SEL _cmd) {
    UIEdgeInsets insets = orig_safeAreaInsets(self, _cmd);

    // Strip the asymmetrical right-side rail inset (folded & unfolded landscape)
    if (insets.right > 20.0 && insets.left < 10.0) {
        insets.right = 0.0;
    }

    return insets;
}

__attribute__((constructor))
static void initDuoBoundsFix(void) {
    Method m = class_getInstanceMethod([UIView class], @selector(safeAreaInsets));
    if (m) {
        orig_safeAreaInsets = (UIEdgeInsets (*)(id, SEL))method_getImplementation(m);
        method_setImplementation(m, (IMP)swizzled_safeAreaInsets);
    }
}
