#include "vibrator.h"

#import <UIKit/UIKit.h>

void Vibrator::vibrate(int milliseconds)
{
    if (!m_enabled)
        return;
    // iOS has no duration-based vibration API; map duration to haptic strength.
    UIImpactFeedbackStyle style = milliseconds >= 300 ? UIImpactFeedbackStyleHeavy
                                : milliseconds >= 100 ? UIImpactFeedbackStyleMedium
                                                      : UIImpactFeedbackStyleLight;
    UIImpactFeedbackGenerator *generator = [[UIImpactFeedbackGenerator alloc] initWithStyle:style];
    [generator prepare];
    [generator impactOccurred];
}
