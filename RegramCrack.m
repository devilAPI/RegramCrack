#import <Foundation/Foundation.h>
#import <mach-o/loader.h>
#import <mach-o/dyld.h>
#import <mach/machine.h>
#import <objc/runtime.h>
#import <dispatch/dispatch.h>
#import <dlfcn.h>
#import <string.h>
#import <stdint.h>
#import <stdbool.h>

static void *RGCrackImage741;
static IMP RGOriginalHostLicense741;
static IMP RGOriginalFlagsKnown741;
static dispatch_source_t RGRefreshTimer741;
static id RGActivationObserver741;
static const char RGLocalProduct741[] = "\"6\"";

static uint64_t RGRead64(const void *pointer) {
    uint64_t value;
    memcpy(&value, pointer, sizeof(value));
    return value;
}

static uint32_t RGRead32(const void *pointer) {
    uint32_t value;
    memcpy(&value, pointer, sizeof(value));
    return value;
}

static uint8_t RGRead8(const void *pointer) {
    return *(const uint8_t *)pointer;
}

static void RGWrite64(void *pointer, uint64_t value) {
    memcpy(pointer, &value, sizeof(value));
}

static void RGWrite32(void *pointer, uint32_t value) {
    memcpy(pointer, &value, sizeof(value));
}

static void RGWrite8(void *pointer, uint8_t value) {
    *(uint8_t *)pointer = value;
}

static void RGWritePointer(void *pointer, const void *value) {
    memcpy(pointer, &value, sizeof(value));
}

static bool RGImage741Matches(const struct mach_header_64 *header) {
    if (header == NULL || header->magic != MH_MAGIC_64 || header->cputype != CPU_TYPE_ARM64) {
        return false;
    }

    uint32_t count = header->ncmds;
    if (count == 0 || count >= 0x81 || header->sizeofcmds >= 0x10001) {
        return false;
    }

    const uint8_t *base = (const uint8_t *)header;
    const uint8_t *cursor = (const uint8_t *)(header + 1);
    const uint8_t *end = cursor + header->sizeofcmds;
    bool uuidMatch = false;
    bool textMatch = false;
    bool dataMatch = false;

    while (count-- > 0) {
        if ((size_t)(end - cursor) < 8) {
            return false;
        }
        const struct load_command *command = (const struct load_command *)cursor;
        uint32_t commandSize = command->cmdsize;
        if (commandSize < 8 || (size_t)(end - cursor) < commandSize) {
            return false;
        }

        if (commandSize >= 0x18 && command->cmd == LC_UUID) {
            const struct uuid_command *uuid = (const struct uuid_command *)command;
            uint64_t first = RGRead64(uuid->uuid);
            uint64_t second = RGRead64(uuid->uuid + 8);
            uuidMatch = first == 0x4132d296c95a4525ULL && second == 0xcf6dab1eed0ea3b3ULL;
        } else if (commandSize > 0x47 && command->cmd == LC_SEGMENT_64) {
            const struct segment_command_64 *segment = (const struct segment_command_64 *)command;
            if (strncmp(segment->segname, "__TEXT", 16) == 0) {
                textMatch = segment->vmaddr == 0 && segment->vmsize == 0xdb0000;
            }
            if (strncmp(segment->segname, "__DATA", 16) == 0) {
                // Require the __DATA segment to be writable (VM_PROT_WRITE).
                dataMatch = segment->vmaddr == 0xe60000 && segment->vmsize == 0x1b4000 && (segment->initprot & 0x2) != 0;
            }
        }
        cursor += commandSize;
    }

    if (cursor != end || !uuidMatch || !textMatch || !dataMatch) {
        return false;
    }

    static const struct {
        uint32_t offset;
        uint64_t value;
    } checks[] = {
        {0x609c20, 0x91059108f0005028ULL},
        {0x609c28, 0x7100051f39400108ULL},
        {0x609c30, 0xb0004ee854000141ULL},
        {0x609c38, 0xf9400108911d4108ULL},
        {0x75c5c0, 0x91059273900045b3ULL},
        {0x75c5c8, 0x7100051f39400268ULL},
        {0x75c5d0, 0xd000445654000be1ULL},
        {0x75c5d8, 0xf94002c8911d42d6ULL},
        {0x75c818, 0x91058129900045a9ULL},
        {0x75c820, 0xf94002aab9400129ULL},
        {0x75c828, 0xfa4a02606b09011fULL},
    };
    for (size_t index = 0; index < sizeof(checks) / sizeof(checks[0]); index++) {
        if (RGRead64(base + checks[index].offset) != checks[index].value) {
            return false;
        }
    }
    return RGRead32(base + 0x75c830) == 0x540000a1;
}

static uint64_t RGApplyLicense741(void *image) {
    bool matches = RGImage741Matches((const struct mach_header_64 *)image);
    if (!matches) {
        return 0;
    }

    uint8_t *base = (uint8_t *)image;
    char *product = *(char **)(base + 0xfe6750);
    uint64_t value = RGRead64(base + 0x1010148);
    const uint64_t mask = 0x6c3f19a7e25d84b1ULL;
    uint64_t transformed = value == mask ? value : value ^ mask;
    uint64_t original = value == mask ? 0 : value;

    bool valid = product != NULL &&
        product == *(char **)(base + 0xfe6758) &&
        product == *(char **)(base + 0x1010120) &&
        product == *(char **)(base + 0x1010128) &&
        RGRead8(base + 0x1010134) == 1 &&
        RGRead32(base + 0x1010138) == 2 &&
        RGRead64(base + 0x1010140) == 0 &&
        RGRead64(base + 0x1010148) == original &&
        RGRead64(base + 0x1010150) == transformed &&
        RGRead64(base + 0x1010158) == transformed &&
        RGRead32(base + 0x1010160) == 0xb874a9f &&
        RGRead8(base + 0x1010164) == 1;

    if (valid && strcmp(product, "\"6\"") == 0) {
        return matches;
    }

    RGWrite8(base + 0x1010164, 0);
    RGWritePointer(base + 0xfe6750, RGLocalProduct741);
    RGWritePointer(base + 0xfe6758, RGLocalProduct741);
    RGWritePointer(base + 0x1010120, RGLocalProduct741);
    RGWritePointer(base + 0x1010128, RGLocalProduct741);
    RGWrite8(base + 0x1010134, 1);
    RGWrite64(base + 0x1010140, 0);
    RGWrite64(base + 0x1010148, original);
    RGWrite64(base + 0x1010150, transformed);
    RGWrite64(base + 0x1010158, transformed);
    RGWrite32(base + 0x1010160, 0xb874a9f);
    RGWrite32(base + 0x1010138, 2);
    RGWrite8(base + 0x1010164, 1);
    return matches;
}

static bool RGInstallTypedInstanceHook(Class class, SEL selector, const char *types, IMP replacement, IMP *original) {
    if (class == Nil) {
        return false;
    }
    Method method = class_getInstanceMethod(class, selector);
    if (method == NULL || strcmp(method_getTypeEncoding(method), types) != 0) {
        return false;
    }

    IMP current = method_getImplementation(method);
    if (*original != NULL) {
        return current == replacement;
    }
    if (current == replacement) {
        return false;
    }

    *original = current;
    if (!class_addMethod(class, selector, replacement, types)) {
        method = class_getInstanceMethod(class, selector);
        *original = method_setImplementation(method, replacement);
    }
    return true;
}

static BOOL RGHostLicense741(id self, SEL command) {
    id retainedSelf = [self retain];
    RGApplyLicense741(RGCrackImage741);
    BOOL result = NO;
    if (RGOriginalHostLicense741 != NULL) {
        result = ((BOOL (*)(id, SEL))RGOriginalHostLicense741)(retainedSelf, command);
    }
    [retainedSelf release];
    return result;
}

static BOOL RGFlagsKnown741(id self, SEL command, BOOL known) {
    id retainedSelf = [self retain];
    uint64_t result = RGApplyLicense741(RGCrackImage741);
    if (RGOriginalFlagsKnown741 != NULL) {
        ((void (*)(id, SEL, BOOL))RGOriginalFlagsKnown741)(retainedSelf, command, known | result);
    }
    [retainedSelf release];
    return NO;
}

static void RGRetryCrack741(unsigned long retryCount) {
    Class hostClass = NSClassFromString(@"RGSettingsHost");
    Class flagsClass = NSClassFromString(@"RGFlagsStore");
    SEL hostSelector = sel_registerName("settingsHasValidLicense");
    SEL flagsSelector = sel_registerName("licenseKnown:");

    if (RGOriginalHostLicense741 == NULL) {
        Method method = class_getInstanceMethod(hostClass, hostSelector);
        IMP implementation = method == NULL ? NULL : method_getImplementation(method);
        Dl_info info;
        if (implementation == NULL || dladdr(implementation, &info) == 0 ||
            (uint8_t *)info.dli_fbase + 0x609c20 != (uint8_t *)implementation ||
            !RGImage741Matches((const struct mach_header_64 *)info.dli_fbase)) {
            goto retry;
        }
    }
    if (RGOriginalFlagsKnown741 == NULL) {
        Method method = class_getInstanceMethod(flagsClass, flagsSelector);
        IMP implementation = method == NULL ? NULL : method_getImplementation(method);
        Dl_info info;
        if (implementation == NULL || dladdr(implementation, &info) == 0 ||
            (uint8_t *)info.dli_fbase + 0x9b3d74 != (uint8_t *)implementation ||
            !RGImage741Matches((const struct mach_header_64 *)info.dli_fbase)) {
            goto retry;
        }
    }

    if (RGInstallTypedInstanceHook(hostClass, hostSelector, "B16@0:8", (IMP)RGHostLicense741, &RGOriginalHostLicense741) &&
        RGInstallTypedInstanceHook(flagsClass, flagsSelector, "v20@0:8B16", (IMP)RGFlagsKnown741, &RGOriginalFlagsKnown741)) {
        return;
    }

retry:
    if (retryCount < 0x14) {
        dispatch_after(dispatch_time(0, 250000000), dispatch_get_main_queue(), ^{
            RGRetryCrack741(retryCount + 1);
        });
    } else {
        NSLog(@"[RegramCrack741] Unsupported image, method signature or existing wrapper; hooks skipped");
    }
}

static void RGAdded741(const struct mach_header *header, intptr_t slide) {
    void *image = (void *)header;
    (void)slide;
    if (!RGImage741Matches((const struct mach_header_64 *)image)) {
        return;
    }
    RGCrackImage741 = image;
    RGApplyLicense741(image);
}

static void RGRemoved741(const struct mach_header *header, intptr_t slide) {
    void *image = (void *)header;
    (void)slide;
    __sync_bool_compare_and_swap(&RGCrackImage741, image, NULL);
}

__attribute__((constructor)) static void RGInitializeCrack741(void) {
    _dyld_register_func_for_add_image(RGAdded741);
    _dyld_register_func_for_remove_image(RGRemoved741);

    dispatch_queue_t queue = dispatch_queue_create("com.regram.local-features.72", NULL);
    RGRefreshTimer741 = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0, queue);
    if (RGRefreshTimer741 != NULL) {
        dispatch_source_set_timer(RGRefreshTimer741, 0, 250000000, 50000000);
        dispatch_source_set_event_handler(RGRefreshTimer741, ^{
            RGApplyLicense741(RGCrackImage741);
        });
        dispatch_resume(RGRefreshTimer741);
    }

    dispatch_async(dispatch_get_main_queue(), ^{
        RGApplyLicense741(RGCrackImage741);
        RGRetryCrack741(0);
        RGActivationObserver741 = [[NSNotificationCenter defaultCenter]
            addObserverForName:@"UIApplicationDidBecomeActiveNotification"
                        object:nil
                         queue:[NSOperationQueue mainQueue]
                    usingBlock:^(NSNotification *note) {
                        RGApplyLicense741(RGCrackImage741);
                    }];
    });
}
