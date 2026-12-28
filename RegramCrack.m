#import <Foundation/Foundation.h>
#import <mach-o/dyld.h>
#import <objc/runtime.h>
#import <dispatch/dispatch.h>
#import <string.h>
#import <stdbool.h>

static IMP RGOriginalFlagsKnown = NULL;
static id RGActivationObserver = nil;
static bool RGHooksInstalled = false;
static bool RGRetryPending = false;
static bool RGLoggedFailure = false;

static void RGRetryCrack(unsigned attempt);

static BOOL RGReturnYes(id self, SEL command) {
    (void)self;
    (void)command;
    return YES;
}

static BOOL RGReturnNo(id self, SEL command) {
    (void)self;
    (void)command;
    return NO;
}

static void RGNoOp(id self, SEL command) {
    (void)self;
    (void)command;
}

static void RGFlagsKnown(id self, SEL command, BOOL known) {
    (void)known;
    IMP original = RGOriginalFlagsKnown;
    if (original != NULL) {
        ((void (*)(id, SEL, BOOL))original)(self, command, YES);
    }
}

typedef struct {
    const char *className;
    const char *selectorName;
    bool classMethod;
    IMP replacement;
    IMP *original;
} RGHookSpec;

static const RGHookSpec RGHookSpecs[] = {
    { "FRContentUI", "isLicensed", true, (IMP)RGReturnYes, NULL },
    { "RGSettingsHost", "settingsHasValidLicense", false, (IMP)RGReturnYes, NULL },
    { "RGSettingsHost", "settingsKeyIsLocked:", false, (IMP)RGReturnNo, NULL },
    { "RGSettingsHost", "settingsPresentPurchaseFlowFromController:completion:", false, (IMP)RGNoOp, NULL },
    { "RGFlagsStore", "licenseKnown:", false, (IMP)RGFlagsKnown, &RGOriginalFlagsKnown },
    { "RGThemeFontsHost", "fontsPresentLicensePromptFromController:", false, (IMP)RGNoOp, NULL },
    { "RGThemeLibraryHost", "contentIsLicensed", false, (IMP)RGReturnYes, NULL },
    { "RGThemeLibraryHost", "contentPresentLicensePromptForError:fromController:", false, (IMP)RGNoOp, NULL },
    { "RGReelsLimitViewController", "requireLicense", false, (IMP)RGReturnNo, NULL },
    { "RGReelsLimitViewController", "presentLicenseAlert", false, (IMP)RGNoOp, NULL },
    { "RGDeviceIdentityController", "presentLicenseAlert", false, (IMP)RGNoOp, NULL },
};

static void RGScheduleRetry(unsigned attempt) {
    if (RGRetryPending) {
        return;
    }
    RGRetryPending = true;
    dispatch_after(dispatch_time(0, 250000000), dispatch_get_main_queue(), ^{
        RGRetryPending = false;
        RGRetryCrack(attempt);
    });
}

static void RGRetryCrack(unsigned attempt) {
    if (RGHooksInstalled) {
        return;
    }

    const size_t specCount = sizeof(RGHookSpecs) / sizeof(RGHookSpecs[0]);
    bool installedAny = false;
    bool missingAny = false;

    for (size_t index = 0; index < specCount; index++) {
        const RGHookSpec *spec = &RGHookSpecs[index];
        Class cls = objc_getClass(spec->className);
        if (cls == Nil) {
            missingAny = true;
            continue;
        }

        SEL selector = sel_registerName(spec->selectorName);
        Method method = spec->classMethod ? class_getClassMethod(cls, selector) : class_getInstanceMethod(cls, selector);
        if (method == NULL) {
            missingAny = true;
            continue;
        }

        IMP current = method_getImplementation(method);
        if (spec->original != NULL && *spec->original == NULL) {
            *spec->original = current;
        }
        if (current != spec->replacement) {
            method_setImplementation(method, spec->replacement);
        }
        installedAny = true;
    }

    if (missingAny) {
        if (attempt < 80) {
            RGScheduleRetry(attempt + 1);
        } else if (!RGLoggedFailure) {
            RGLoggedFailure = true;
            if (installedAny) {
                NSLog(@"[RegramCrack] Some Regram classes or methods not found; remaining hooks skipped");
            } else {
                NSLog(@"[RegramCrack] Regram classes or methods not found; hooks skipped");
            }
        }
        return;
    }

    RGHooksInstalled = true;
    NSLog(@"[RegramCrack] Installed runtime license hooks");
}

static void RGAdded(const struct mach_header *header, intptr_t slide) {
    (void)header;
    (void)slide;
    dispatch_async(dispatch_get_main_queue(), ^{
        RGRetryCrack(0);
    });
}

__attribute__((constructor)) static void RGInitializeCrack(void) {
    _dyld_register_func_for_add_image(RGAdded);

    dispatch_async(dispatch_get_main_queue(), ^{
        RGRetryCrack(0);
        RGActivationObserver = [[NSNotificationCenter defaultCenter]
            addObserverForName:@"UIApplicationDidBecomeActiveNotification"
                        object:nil
                         queue:[NSOperationQueue mainQueue]
                    usingBlock:^(NSNotification *note) {
                        (void)note;
                        if (!RGHooksInstalled) {
                            RGRetryCrack(0);
                        }
                    }];
    });
}
