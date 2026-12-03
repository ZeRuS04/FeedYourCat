#include "vibrator.h"

#import <UIKit/UIKit.h>

// The view of the app's key window. Feedback generators are tied to a view
// (iOS 17.5+); iOS silently drops feedback from generators that have none.
static UIView *fycHostView()
{
    for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
        if (![scene isKindOfClass:UIWindowScene.class])
            continue;
        for (UIWindow *window in ((UIWindowScene *)scene).windows) {
            if (window.isKeyWindow)
                return window.rootViewController.view ?: window;
        }
    }
    return nil;
}

@interface FYCHapticGenerators : NSObject
@property (nonatomic, strong) UIView *view;
@property (nonatomic, strong) UIImpactFeedbackGenerator *light;
@property (nonatomic, strong) UIImpactFeedbackGenerator *medium;
@property (nonatomic, strong) UIImpactFeedbackGenerator *heavy;
@property (nonatomic, strong) UINotificationFeedbackGenerator *notification;
@end

@implementation FYCHapticGenerators
#if !__has_feature(objc_arc)
- (void)dealloc
{
    [_view release];
    [_light release];
    [_medium release];
    [_heavy release];
    [_notification release];
    [super dealloc];
}
#endif
// Creates the generators for the current window view. The window does not
// exist yet when Vibrator is constructed, so this runs on the first feedback
// (and again if the view is ever replaced).
- (BOOL)ensureGenerators
{
    UIView *view = fycHostView();
    if (!view)
        return NO;
    if (view == _view)
        return YES;
    self.view = view;
    self.light = [UIImpactFeedbackGenerator feedbackGeneratorWithStyle:UIImpactFeedbackStyleLight
                                                               forView:view];
    self.medium = [UIImpactFeedbackGenerator feedbackGeneratorWithStyle:UIImpactFeedbackStyleMedium
                                                                forView:view];
    self.heavy = [UIImpactFeedbackGenerator feedbackGeneratorWithStyle:UIImpactFeedbackStyleHeavy
                                                               forView:view];
    self.notification = [UINotificationFeedbackGenerator feedbackGeneratorForView:view];
    return YES;
}
- (void)prepareAll
{
    // keeps the Taptic Engine ready, so the next feedback is not delayed
    [_light prepare];
    [_medium prepare];
    [_heavy prepare];
    [_notification prepare];
}
@end

// The project is compiled without ARC by default; the casts below keep the
// ownership right either way (m_generators holds one strong reference).
Vibrator::Vibrator(QObject *parent) : QObject(parent)
{
#if __has_feature(objc_arc)
    m_generators = (__bridge_retained void *)[[FYCHapticGenerators alloc] init];
#else
    m_generators = (void *)[[FYCHapticGenerators alloc] init];
#endif
}

Vibrator::~Vibrator()
{
    if (m_generators)
        CFRelease(m_generators);
}

void Vibrator::haptic(Feedback feedback)
{
    if (!m_enabled || !m_generators)
        return;
    FYCHapticGenerators *g = (__bridge FYCHapticGenerators *)m_generators;
    if (![g ensureGenerators])
        return;
    const CGPoint center = CGPointMake(CGRectGetMidX(g.view.bounds), CGRectGetMidY(g.view.bounds));
    switch (feedback) {
    case Tap:
        [g.light impactOccurredAtLocation:center];
        break;
    case Feed:
        [g.medium impactOccurredAtLocation:center];
        break;
    case Tiger:
        [g.heavy impactOccurredAtLocation:center];
        break;
    case Penalty:
        [g.notification notificationOccurred:UINotificationFeedbackTypeWarning atLocation:center];
        break;
    case GameOver:
        [g.notification notificationOccurred:UINotificationFeedbackTypeError atLocation:center];
        break;
    }
    [g prepareAll];
}
