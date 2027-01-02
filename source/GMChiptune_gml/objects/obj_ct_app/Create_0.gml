/// The demo's controller: the menu, one page at a time, and the autotest
page = undefined;
tested = false;
page_w = 0;
page_h = 0;
draw_set_circle_precision(24);
display_set_gui_size(DEMO_W, DEMO_H);
if (os_browser == browser_not_a_browser && os_type != os_android && os_type != os_ios) window_set_size(DEMO_W, DEMO_H);

// Unattended run: GMCHIPTUNE_AUTOTEST=1, the argument -autotest, or ?autotest=1 in a browser. Tests, then pictures of every
// page, then the log file, and the game ends
autotest = DEMO_AUTOTEST || (os_browser == browser_not_a_browser && environment_get_variable("GMCHIPTUNE_AUTOTEST") != "");
for (var _i = 0; _i <= parameter_count(); _i++) if (string_pos("autotest", parameter_string(_i)) > 0) autotest = true;
// The unattended run is silent everywhere: everything still plays, at volume 0
if (autotest) audio_master_gain(0);
order = ["tests", "menu", "room", "band", "waves", "run", "player"];
// GMCHIPTUNE_SHOW=1: writes the film of the room to the folder show in the save folder, and its sound
var _show = os_browser == browser_not_a_browser ? environment_get_variable("GMCHIPTUNE_SHOW") : "";
film = _show == "1";
// GMCHIPTUNE_SHOW=<clip>: voices, four, super (the room), band, solo, boy (the concert), waves, gems, boss (the run)
reel = _show != "" && !film ? new CtReel(_show) : undefined;
if (film)
{
    if (directory_exists("show")) directory_destroy("show");
    directory_create("show");
}
first = !autotest;      // the demo starts with the room
turn = -1;
frames = 0;
shot = "";

open_page = function(_name)
{
    if (page != undefined) page.clean();
    page = undefined;
    switch (_name)
    {
        case "room": page = new DemoRoomPage(); break;
        case "band": page = new DemoBandPage(); break;
        case "waves": page = new DemoWavesPage(); break;
        case "run": page = new DemoRunPage(); break;
        case "player": page = new DemoPlayerPage(); break;
        case "tests": page = new DemoTestsPage(); break;
    }
};

if (autotest) exception_unhandled_handler(function(_e)
{
    show_debug_message($"GCT: exception {_e.longMessage}");
    if (os_browser == browser_not_a_browser)
    {
        var _f = file_text_open_write("gmchiptune_autotest_log.txt");
        if (variable_global_exists("ct_state")) for (var _i = 0; _i < array_length(global.ct_state.lines); _i++) file_text_write_string(_f, global.ct_state.lines[_i] + "\n");
        file_text_write_string(_f, $"{_e.longMessage}\nRESULT=FAIL\n");
        file_text_close(_f);
    }
    return 1;
});
