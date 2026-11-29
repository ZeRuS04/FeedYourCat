#include "vibrator.h"

#import <UIKit/UIKit.h>

@interface FYCHapticGenerators : NSObject
@property (nonatomic, strong) UIImpactFeedbackGenerator *light;
@property (nonatomic, strong) UIImpactFeedbackGenerator *medium;
@property (nonatomic, strong) UIImpactFeedbackGenerator *heavy;
@property (nonatomic, strong) UINotificationFeedbackGenerator *notification;
@end

@implementation FYCHapticGenerators
- (instancetype)init
{
    if ((self = [super init])) {
        _light = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleLight];
        _medium = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleMedium];
        _heavy = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleHeavy];
        _notification = [[UINotificationFeedbackGenerator alloc] init];
        [self prepareAll];
    }
    return self;
}
#if !__has_feature(objc_arc)
- (void)dealloc
{
    [_light release];
    [_medium release];
    [_heavy release];
    [_notification release];
    [super dealloc];
}
#endif
- (void)prepareAll
{
    // keeps the Taptic Engine ready, so the feedback is not delayed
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
    switch (feedback) {
    case Tap:
        [g.light impactOccurred];
        break;
    case Feed:
        [g.medium impactOccurred];
        break;
    case Tiger:
        [g.heavy impactOccurred];
        break;
    case Penalty:
        [g.notification notificationOccurred:UINotificationFeedbackTypeWarning];
        break;
    case GameOver:
        [g.notification notificationOccurred:UINotificationFeedbackTypeError];
        break;
    }
    [g prepareAll];
}
