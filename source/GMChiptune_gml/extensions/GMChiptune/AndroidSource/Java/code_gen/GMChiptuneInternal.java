package ${YYAndroidPackageName};
import static com.gamemaker.ExtensionCore.ExtBridge.GMChiptuneBridge.*;
import java.lang.String;
import java.nio.ByteBuffer;

public class GMChiptuneInternal extends RunnerSocial {
    public double __EXT_NATIVE__GMChiptune_queue_buffer(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        return __EXT_JNI__GMChiptune_queue_buffer(__arg_buffer, __arg_buffer_length);
    }
    public String __EXT_NATIVE__chiptune_get_version()
    {
        return __EXT_JNI__chiptune_get_version();
    }
    public String __EXT_NATIVE__chiptune_library_version()
    {
        return __EXT_JNI__chiptune_library_version();
    }
    public double __EXT_NATIVE__chiptune_is_ready()
    {
        return __EXT_JNI__chiptune_is_ready();
    }
    public double __EXT_NATIVE__chiptune_preferred_rate()
    {
        return __EXT_JNI__chiptune_preferred_rate();
    }
    public String __EXT_NATIVE__chiptune_last_error()
    {
        return __EXT_JNI__chiptune_last_error();
    }
    public String __EXT_NATIVE__chiptune_extensions()
    {
        return __EXT_JNI__chiptune_extensions();
    }
    public double __EXT_NATIVE__chiptune_shutdown()
    {
        return __EXT_JNI__chiptune_shutdown();
    }
    public String __EXT_NATIVE__chiptune_probe(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        return __EXT_JNI__chiptune_probe(__arg_buffer, __arg_buffer_length);
    }
    public double __EXT_NATIVE__chiptune_load_buffer(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        return __EXT_JNI__chiptune_load_buffer(__arg_buffer, __arg_buffer_length);
    }
    public double __EXT_NATIVE__chiptune_load_playlist(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        return __EXT_JNI__chiptune_load_playlist(__arg_buffer, __arg_buffer_length);
    }
    public double __EXT_NATIVE__chiptune_free(double music)
    {
        return __EXT_JNI__chiptune_free(music);
    }
    public double __EXT_NATIVE__chiptune_exists(double music)
    {
        return __EXT_JNI__chiptune_exists(music);
    }
    public double __EXT_NATIVE__chiptune_count()
    {
        return __EXT_JNI__chiptune_count();
    }
    public double __EXT_NATIVE__chiptune_track_count(double music)
    {
        return __EXT_JNI__chiptune_track_count(music);
    }
    public double __EXT_NATIVE__chiptune_get_info(ByteBuffer __arg_buffer, double __arg_buffer_length, ByteBuffer __ret_buffer, double __ret_buffer_length)
    {
        return __EXT_JNI__chiptune_get_info(__arg_buffer, __arg_buffer_length, __ret_buffer, __ret_buffer_length);
    }
    public String __EXT_NATIVE__chiptune_get_warning(double music)
    {
        return __EXT_JNI__chiptune_get_warning(music);
    }
    public double __EXT_NATIVE__chiptune_start_track(double music, double track)
    {
        return __EXT_JNI__chiptune_start_track(music, track);
    }
    public double __EXT_NATIVE__chiptune_get_track(double music)
    {
        return __EXT_JNI__chiptune_get_track(music);
    }
    public double __EXT_NATIVE__chiptune_set_option(double music, double option, double value)
    {
        return __EXT_JNI__chiptune_set_option(music, option, value);
    }
    public double __EXT_NATIVE__chiptune_get_option(double music, double option)
    {
        return __EXT_JNI__chiptune_get_option(music, option);
    }
    public double __EXT_NATIVE__chiptune_set_fade(double music, double start, double seconds)
    {
        return __EXT_JNI__chiptune_set_fade(music, start, seconds);
    }
    public double __EXT_NATIVE__chiptune_render(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        return __EXT_JNI__chiptune_render(__arg_buffer, __arg_buffer_length);
    }
    public double __EXT_NATIVE__chiptune_sync(double music, double frames)
    {
        return __EXT_JNI__chiptune_sync(music, frames);
    }
    public double __EXT_NATIVE__chiptune_drop_pending(double music)
    {
        return __EXT_JNI__chiptune_drop_pending(music);
    }
    public double __EXT_NATIVE__chiptune_get_state(double music, ByteBuffer __ret_buffer, double __ret_buffer_length)
    {
        return __EXT_JNI__chiptune_get_state(music, __ret_buffer, __ret_buffer_length);
    }
    public double __EXT_NATIVE__chiptune_is_finished(double music)
    {
        return __EXT_JNI__chiptune_is_finished(music);
    }
    public double __EXT_NATIVE__chiptune_get_rendered(double music)
    {
        return __EXT_JNI__chiptune_get_rendered(music);
    }
    public double __EXT_NATIVE__chiptune_seek(double music, double seconds)
    {
        return __EXT_JNI__chiptune_seek(music, seconds);
    }
    public double __EXT_NATIVE__chiptune_voice_count(double music)
    {
        return __EXT_JNI__chiptune_voice_count(music);
    }
    public String __EXT_NATIVE__chiptune_voice_name(double music, double voice)
    {
        return __EXT_JNI__chiptune_voice_name(music, voice);
    }
    public double __EXT_NATIVE__chiptune_voice_mute(double music, double voice, double muted)
    {
        return __EXT_JNI__chiptune_voice_mute(music, voice, muted);
    }
    public double __EXT_NATIVE__chiptune_voice_is_muted(double music, double voice)
    {
        return __EXT_JNI__chiptune_voice_is_muted(music, voice);
    }
    public double __EXT_NATIVE__chiptune_set_mute_mask(double music, double mask)
    {
        return __EXT_JNI__chiptune_set_mute_mask(music, mask);
    }
    public double __EXT_NATIVE__chiptune_get_mute_mask(double music)
    {
        return __EXT_JNI__chiptune_get_mute_mask(music);
    }
}