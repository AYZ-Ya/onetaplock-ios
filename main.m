#import <UIKit/UIKit.h>
#include <dlfcn.h>
#include <notify.h>
#include <mach/mach_time.h>
#include <unistd.h>

static const char *const ScreenBlanked = "com.apple.springboard.hasBlankedScreen";
static const char *const DeviceLocked = "com.apple.springboard.lockstate";

static BOOL ReadState(const char *name, uint64_t *state) {
    int token;
    if (notify_register_check(name, &token) != NOTIFY_STATUS_OK) return NO;
    uint32_t result = notify_get_state(token, state);
    notify_cancel(token);
    return result == NOTIFY_STATUS_OK;
}

static NSString *LockDevice(void) {
    uint64_t blanked = 0, locked = 0;
    if (!ReadState(ScreenBlanked, &blanked))
        return @"无法读取屏幕状态，请确认通过 TrollStore 安装。";
    if (blanked) return nil; // Do not toggle a screen that is already off.
    void *io = dlopen("/System/Library/Frameworks/IOKit.framework/IOKit", RTLD_NOW | RTLD_LOCAL);
    if (!io) return @"无法加载系统输入接口。";
    CFTypeRef (*create)(CFAllocatorRef) = dlsym(io, "IOHIDEventSystemClientCreate");
    CFTypeRef (*key)(CFAllocatorRef,uint64_t,uint32_t,uint32_t,Boolean,uint32_t) = dlsym(io, "IOHIDEventCreateKeyboardEvent");
    void (*send)(CFTypeRef,CFTypeRef) = dlsym(io, "IOHIDEventSystemClientDispatchEvent");
    if (!create || !key || !send) { dlclose(io); return @"此系统缺少所需的输入接口。"; }
    CFTypeRef client = create(kCFAllocatorDefault);
    if (!client) { dlclose(io); return @"系统输入服务拒绝连接。"; }
    CFTypeRef down = key(kCFAllocatorDefault, mach_absolute_time(), 12, 0x30, true, 0);
    CFTypeRef up = key(kCFAllocatorDefault, mach_absolute_time(), 12, 0x30, false, 0);
    if (!down || !up) {
        if (down) CFRelease(down); if (up) CFRelease(up);
        CFRelease(client); dlclose(io); return @"无法创建锁屏事件。";
    }
    // The display may have turned off while the HID client was being prepared.
    BOOL stateAvailable = ReadState(ScreenBlanked, &blanked);
    if (stateAvailable && !blanked) {
        send(client, down);
        usleep(60000);
        send(client, up);
    }
    CFRelease(down); CFRelease(up); CFRelease(client); dlclose(io);
    if (!stateAvailable) return @"无法读取屏幕状态，请重试。";
    if (blanked) return nil;

    for (int attempt = 0; attempt <= 20; attempt++) {
        if (attempt > 0) usleep(100000);
        if (ReadState(ScreenBlanked, &blanked) && blanked &&
            ReadState(DeviceLocked, &locked) && locked) return nil;
    }
    return @"未检测到锁屏成功，请重试。";
}

@interface LockApp : UIResponder <UIApplicationDelegate>
@property(nonatomic,strong) UIWindow *window;
@property(nonatomic,strong) UILabel *errorLabel;
@property(nonatomic,strong) UIButton *retry;
@property(nonatomic) UIBackgroundTaskIdentifier task;
@end

@implementation LockApp
- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)options {
    self.task = UIBackgroundTaskInvalid;
    [self startLock];
    return YES;
}
- (void)showError:(NSString *)error {
    if (!self.window) {
        self.window = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
        UIViewController *vc = [UIViewController new];
        vc.view.backgroundColor = [UIColor colorWithWhite:0.04 alpha:1];
        self.errorLabel = [UILabel new];
        self.errorLabel.textColor = UIColor.whiteColor;
        self.errorLabel.textAlignment = NSTextAlignmentCenter;
        self.errorLabel.numberOfLines = 0;
        self.errorLabel.font = [UIFont systemFontOfSize:20];
        self.errorLabel.translatesAutoresizingMaskIntoConstraints = NO;
        self.retry = [UIButton buttonWithType:UIButtonTypeSystem];
        [self.retry setTitle:@"重试锁屏" forState:UIControlStateNormal];
        self.retry.titleLabel.font = [UIFont systemFontOfSize:19];
        self.retry.translatesAutoresizingMaskIntoConstraints = NO;
        [self.retry addTarget:self action:@selector(startLock) forControlEvents:UIControlEventTouchUpInside];
        [vc.view addSubview:self.errorLabel]; [vc.view addSubview:self.retry];
        [NSLayoutConstraint activateConstraints:@[
            [self.errorLabel.centerXAnchor constraintEqualToAnchor:vc.view.centerXAnchor],
            [self.errorLabel.centerYAnchor constraintEqualToAnchor:vc.view.centerYAnchor],
            [self.errorLabel.widthAnchor constraintLessThanOrEqualToConstant:500],
            [self.errorLabel.leadingAnchor constraintGreaterThanOrEqualToAnchor:vc.view.leadingAnchor constant:28],
            [self.errorLabel.trailingAnchor constraintLessThanOrEqualToAnchor:vc.view.trailingAnchor constant:-28],
            [self.retry.centerXAnchor constraintEqualToAnchor:vc.view.centerXAnchor],
            [self.retry.topAnchor constraintEqualToAnchor:self.errorLabel.bottomAnchor constant:24]
        ]];
        self.window.rootViewController = vc;
    }
    self.errorLabel.text = error; self.retry.enabled = YES;
    [self.window makeKeyAndVisible];
}
- (void)endLockTask {
    if (self.task == UIBackgroundTaskInvalid) return;
    UIBackgroundTaskIdentifier task = self.task;
    self.task = UIBackgroundTaskInvalid;
    [UIApplication.sharedApplication endBackgroundTask:task];
}
- (void)startLock {
    self.retry.enabled = NO;
    // Keep the key release and state check alive briefly after the screen goes off.
    self.task = [UIApplication.sharedApplication beginBackgroundTaskWithExpirationHandler:^{
        [self endLockTask];
    }];
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        @autoreleasepool {
            NSString *error = LockDevice();
            if (!error) exit(0); // Prevent another automatic lock when the user unlocks.
            dispatch_async(dispatch_get_main_queue(), ^{
                [self endLockTask];
                [self showError:error];
            });
        }
    });
}
@end

int main(int argc, char *argv[]) {
    @autoreleasepool { return UIApplicationMain(argc, argv, nil, NSStringFromClass(LockApp.class)); }
}
