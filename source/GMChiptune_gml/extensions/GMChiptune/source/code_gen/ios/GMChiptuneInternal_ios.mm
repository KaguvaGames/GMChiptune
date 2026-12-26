// ##### extgen :: Auto-generated file do not edit!! #####

#import "GMChiptuneInternal_ios.h"
#import "native/GMChiptuneInternal_exports.h"
#import <objc/runtime.h>


extern "C" const char* extOptGetString(char* _ext, char* _opt);

// Adapter: matches const signature expected by the C++ API
static const char* ExtOptGetString(const char* ext, const char* opt)
{
    return extOptGetString(const_cast<char*>(ext), const_cast<char*>(opt));
}

static BOOL GMIsSubclassOf(Class cls, Class base)
{
    for (Class c = cls; c != Nil; c = class_getSuperclass(c)) {
        if (c == base) return YES;
    }
    return NO;
}

static void GMInjectSelectorsIntoSubclass(Class subclass, Class base)
{
    // Build set of methods already defined on subclass
    unsigned subCount = 0;
    Method *subList = class_copyMethodList(subclass, &subCount);

    CFMutableSetRef owned = CFSetCreateMutable(kCFAllocatorDefault, 0, NULL);
    for (unsigned i = 0; i < subCount; ++i) {
        CFSetAddValue(owned, method_getName(subList[i]));
    }

    // Walk base class methods
    unsigned baseCount = 0;
    Method *baseList = class_copyMethodList(base, &baseCount);

    for (unsigned i = 0; i < baseCount; ++i) {
        SEL sel = method_getName(baseList[i]);
        const char *name = sel_getName(sel);

        // Only inject extension selectors (methods prefixed with __EXT_NATIVE__)
        if (!name || strncmp(name, "__EXT_NATIVE__", 13) != 0) continue;

        // Add only if subclass doesn't already have it
        if (!CFSetContainsValue(owned, sel)) {
            IMP imp = method_getImplementation(baseList[i]);
            const char *types = method_getTypeEncoding(baseList[i]);
            if (class_addMethod(subclass, sel, imp, types)) {
                CFSetAddValue(owned, sel);
            }
        }
    }

    if (subList) free(subList);
    if (baseList) free(baseList);
    if (owned) CFRelease(owned);
}

@implementation GMChiptuneInternal

+ (void)load
{
    // Find all loaded classes
    int num = objc_getClassList(NULL, 0);
    if (num <= 0) return;

    Class *classes = (Class *)malloc(sizeof(Class) * (unsigned)num);
    num = objc_getClassList(classes, num);

    Class base = [GMChiptuneInternal class];

    for (int i = 0; i < num; ++i) {
        Class cls = classes[i];
        if (cls == base) continue;

        // We only care about direct or indirect subclasses
        if (GMIsSubclassOf(cls, base)) {
            GMInjectSelectorsIntoSubclass(cls, base);
        }
    }

    free(classes);

    gm::details::GMRTRunnerInterface ri{};
    ri.ExtOptGetString = &ExtOptGetString;
    GMExtensionInitialise(&ri, sizeof(ri));
}

- (char*)__EXT_NATIVE__chiptune_get_version
{
    return __EXT_NATIVE__chiptune_get_version();
}
- (char*)__EXT_NATIVE__chiptune_library_version
{
    return __EXT_NATIVE__chiptune_library_version();
}
- (double)__EXT_NATIVE__chiptune_is_ready
{
    return __EXT_NATIVE__chiptune_is_ready();
}
- (double)__EXT_NATIVE__chiptune_preferred_rate
{
    return __EXT_NATIVE__chiptune_preferred_rate();
}
- (char*)__EXT_NATIVE__chiptune_last_error
{
    return __EXT_NATIVE__chiptune_last_error();
}
- (char*)__EXT_NATIVE__chiptune_extensions
{
    return __EXT_NATIVE__chiptune_extensions();
}
- (double)__EXT_NATIVE__chiptune_shutdown
{
    return __EXT_NATIVE__chiptune_shutdown();
}
- (char*)__EXT_NATIVE__chiptune_probe:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    return __EXT_NATIVE__chiptune_probe(__arg_buffer, __arg_buffer_length);
}
- (double)__EXT_NATIVE__chiptune_load_buffer:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    return __EXT_NATIVE__chiptune_load_buffer(__arg_buffer, __arg_buffer_length);
}
- (double)__EXT_NATIVE__chiptune_load_playlist:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    return __EXT_NATIVE__chiptune_load_playlist(__arg_buffer, __arg_buffer_length);
}
- (double)__EXT_NATIVE__chiptune_free:(double)music
{
    return __EXT_NATIVE__chiptune_free(music);
}
- (double)__EXT_NATIVE__chiptune_exists:(double)music
{
    return __EXT_NATIVE__chiptune_exists(music);
}
- (double)__EXT_NATIVE__chiptune_count
{
    return __EXT_NATIVE__chiptune_count();
}
- (double)__EXT_NATIVE__chiptune_track_count:(double)music
{
    return __EXT_NATIVE__chiptune_track_count(music);
}
- (double)__EXT_NATIVE__chiptune_get_info:(char*)__arg_buffer arg1:(double)__arg_buffer_length arg2:(char*)__ret_buffer arg3:(double)__ret_buffer_length
{
    return __EXT_NATIVE__chiptune_get_info(__arg_buffer, __arg_buffer_length, __ret_buffer, __ret_buffer_length);
}
- (char*)__EXT_NATIVE__chiptune_get_warning:(double)music
{
    return __EXT_NATIVE__chiptune_get_warning(music);
}
- (double)__EXT_NATIVE__chiptune_start_track:(double)music arg1:(double)track
{
    return __EXT_NATIVE__chiptune_start_track(music, track);
}
- (double)__EXT_NATIVE__chiptune_get_track:(double)music
{
    return __EXT_NATIVE__chiptune_get_track(music);
}
- (double)__EXT_NATIVE__chiptune_set_option:(double)music arg1:(double)option arg2:(double)value
{
    return __EXT_NATIVE__chiptune_set_option(music, option, value);
}
- (double)__EXT_NATIVE__chiptune_get_option:(double)music arg1:(double)option
{
    return __EXT_NATIVE__chiptune_get_option(music, option);
}
- (double)__EXT_NATIVE__chiptune_set_fade:(double)music arg1:(double)start arg2:(double)seconds
{
    return __EXT_NATIVE__chiptune_set_fade(music, start, seconds);
}
- (double)__EXT_NATIVE__chiptune_render:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    return __EXT_NATIVE__chiptune_render(__arg_buffer, __arg_buffer_length);
}
- (double)__EXT_NATIVE__chiptune_sync:(double)music arg1:(double)frames
{
    return __EXT_NATIVE__chiptune_sync(music, frames);
}
- (double)__EXT_NATIVE__chiptune_drop_pending:(double)music
{
    return __EXT_NATIVE__chiptune_drop_pending(music);
}
- (double)__EXT_NATIVE__chiptune_get_state:(double)music arg1:(char*)__ret_buffer arg2:(double)__ret_buffer_length
{
    return __EXT_NATIVE__chiptune_get_state(music, __ret_buffer, __ret_buffer_length);
}
- (double)__EXT_NATIVE__chiptune_is_finished:(double)music
{
    return __EXT_NATIVE__chiptune_is_finished(music);
}
- (double)__EXT_NATIVE__chiptune_get_rendered:(double)music
{
    return __EXT_NATIVE__chiptune_get_rendered(music);
}
- (double)__EXT_NATIVE__chiptune_seek:(double)music arg1:(double)seconds
{
    return __EXT_NATIVE__chiptune_seek(music, seconds);
}
- (double)__EXT_NATIVE__chiptune_voice_count:(double)music
{
    return __EXT_NATIVE__chiptune_voice_count(music);
}
- (char*)__EXT_NATIVE__chiptune_voice_name:(double)music arg1:(double)voice
{
    return __EXT_NATIVE__chiptune_voice_name(music, voice);
}
- (double)__EXT_NATIVE__chiptune_voice_mute:(double)music arg1:(double)voice arg2:(double)muted
{
    return __EXT_NATIVE__chiptune_voice_mute(music, voice, muted);
}
- (double)__EXT_NATIVE__chiptune_voice_is_muted:(double)music arg1:(double)voice
{
    return __EXT_NATIVE__chiptune_voice_is_muted(music, voice);
}
- (double)__EXT_NATIVE__chiptune_set_mute_mask:(double)music arg1:(double)mask
{
    return __EXT_NATIVE__chiptune_set_mute_mask(music, mask);
}
- (double)__EXT_NATIVE__chiptune_get_mute_mask:(double)music
{
    return __EXT_NATIVE__chiptune_get_mute_mask(music);
}
- (double)__EXT_NATIVE__GMChiptune_queue_buffer:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    return __EXT_NATIVE__GMChiptune_queue_buffer(__arg_buffer, __arg_buffer_length);
}
@end

