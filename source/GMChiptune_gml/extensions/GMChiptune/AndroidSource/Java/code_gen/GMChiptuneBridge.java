package com.gamemaker.ExtensionCore.ExtBridge;
import java.lang.String;
import java.nio.ByteBuffer;
import ${YYAndroidPackageName}.GMExtUtils;

public final class GMChiptuneBridge {
    static {
        // this is the extension lib name
        System.loadLibrary("GMChiptune");
        nativeRegister();
    }
    // this registers the native functions on the C++ layer
    private static native void nativeRegister();

    public static String __EXT_JAVA__GetExtensionOption(String extName, String optName)
    {
        return GMExtUtils.GetExtensionOption(extName, optName);
    }

    public static native double __EXT_JNI__GMChiptune_queue_buffer(ByteBuffer __arg_buffer, double __arg_buffer_length);
    public static native String __EXT_JNI__chiptune_get_version();
    public static native String __EXT_JNI__chiptune_library_version();
    public static native double __EXT_JNI__chiptune_is_ready();
    public static native double __EXT_JNI__chiptune_preferred_rate();
    public static native String __EXT_JNI__chiptune_last_error();
    public static native String __EXT_JNI__chiptune_extensions();
    public static native double __EXT_JNI__chiptune_shutdown();
    public static native String __EXT_JNI__chiptune_probe(ByteBuffer __arg_buffer, double __arg_buffer_length);
    public static native double __EXT_JNI__chiptune_load_buffer(ByteBuffer __arg_buffer, double __arg_buffer_length);
    public static native double __EXT_JNI__chiptune_load_playlist(ByteBuffer __arg_buffer, double __arg_buffer_length);
    public static native double __EXT_JNI__chiptune_free(double music);
    public static native double __EXT_JNI__chiptune_exists(double music);
    public static native double __EXT_JNI__chiptune_count();
    public static native double __EXT_JNI__chiptune_track_count(double music);
    public static native double __EXT_JNI__chiptune_get_info(ByteBuffer __arg_buffer, double __arg_buffer_length, ByteBuffer __ret_buffer, double __ret_buffer_length);
    public static native String __EXT_JNI__chiptune_get_warning(double music);
    public static native double __EXT_JNI__chiptune_start_track(double music, double track);
    public static native double __EXT_JNI__chiptune_get_track(double music);
    public static native double __EXT_JNI__chiptune_set_option(double music, double option, double value);
    public static native double __EXT_JNI__chiptune_get_option(double music, double option);
    public static native double __EXT_JNI__chiptune_set_fade(double music, double start, double seconds);
    public static native double __EXT_JNI__chiptune_render(ByteBuffer __arg_buffer, double __arg_buffer_length);
    public static native double __EXT_JNI__chiptune_sync(double music, double frames);
    public static native double __EXT_JNI__chiptune_drop_pending(double music);
    public static native double __EXT_JNI__chiptune_get_state(double music, ByteBuffer __ret_buffer, double __ret_buffer_length);
    public static native double __EXT_JNI__chiptune_is_finished(double music);
    public static native double __EXT_JNI__chiptune_get_rendered(double music);
    public static native double __EXT_JNI__chiptune_seek(double music, double seconds);
    public static native double __EXT_JNI__chiptune_voice_count(double music);
    public static native String __EXT_JNI__chiptune_voice_name(double music, double voice);
    public static native double __EXT_JNI__chiptune_voice_mute(double music, double voice, double muted);
    public static native double __EXT_JNI__chiptune_voice_is_muted(double music, double voice);
    public static native double __EXT_JNI__chiptune_set_mute_mask(double music, double mask);
    public static native double __EXT_JNI__chiptune_get_mute_mask(double music);
}