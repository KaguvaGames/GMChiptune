draw_clear(DEMO_BACK);
if (page != undefined)
{
    page.draw();
    if (page != undefined && !film && reel == undefined)
    {
        demo_text(DEMO_W / 2, 14, page.title, DEMO_TEXT, 30, fa_center);
        if (demo_button(12, 8, 210, 50, "< Back to menu")) open_page("menu");
    }
    exit;
}
demo_text(DEMO_W / 2, 26, "GMChiptune", c_white, 64, fa_center);
demo_text(DEMO_W / 2, 124, "The music of old consoles and computers for GameMaker, in a few kilobytes", DEMO_SOFT, 26, fa_center);
demo_text(DEMO_W / 2, 160, "NES  Game Boy  Super Nintendo  Master System  Genesis  PC Engine  MSX  ZX Spectrum  Atari", DEMO_SOFT, 20, fa_center);
var _cards = [
    ["room", "One tune, four chips", "Every voice of the chip is a\ncreature on the television"],
    ["band", "The concert", "Every voice is a musician with\nits own lamp: mute, faster, slower"],
    ["waves", "Waves", "The sound of every voice flies\noff to the horizon"],
    ["run", "The run", "Each crystal brings a voice back.\nThe monster leaves drums and bass"],
    ["player", "Player", "Eleven files, one for each format:\ntracks, titles, tempo, loops and voices"],
    ["tests", "Self-test", "The same samples as on every\nother platform, and much more"]];
var _go = "";
for (var _i = 0; _i < 6; _i++)
{
    var _x = 40 + (_i mod 3) * 405, _y = 212 + (_i div 3) * 196;
    var _over = demo_mouse_in(_x, _y, 390, 180);
    demo_round(_x, _y, 390, 180, _over ? #2c3a55 : DEMO_PANEL, 24);
    demo_round(_x, _y + 24, 8, 132, demo_color(_i * 3), 6);
    demo_text(_x + 34, _y + 24, _cards[_i][1], c_white, 32);
    demo_text(_x + 34, _y + 86, _cards[_i][2], DEMO_SOFT, 19);
    if (_over && mouse_check_button_pressed(mb_left) && !autotest) _go = _cards[_i][0];
}
var _ready = chiptune_is_ready();
demo_text(DEMO_W / 2, 620, _ready ? $"GMChiptune {chiptune_get_version()} with libgme {chiptune_library_version()} (LGPL-2.1, its own library)" : "One moment...", DEMO_SOFT, 20, fa_center);
demo_text(DEMO_W / 2, 652, "The music was written for this demo by Kaguva (CC0).", DEMO_SOFT, 20, fa_center);
if (_go != "" && _ready) open_page(_go);
