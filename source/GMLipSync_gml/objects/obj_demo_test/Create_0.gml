/// Runs the self-test, a little in each frame, so that a browser doesn't think it hangs
passed = 0;
failed = 0;
lines = "";
stage = 0;
stage_name = "";
ended = false;
began = get_timer();
making = demo_switch("make") != "";    // makes the tracks of the demo instead
stages = making ? [["make", t_make]] : [["the same as Python", t_same], ["formats", t_formats], ["pieces", t_pieces], ["text", t_text], ["tracks", t_tracks], ["saving", t_saving], ["sets", t_sets], ["wrong", t_wrong], ["shaders", t_shaders], ["speed", t_speed]];
t_log($"GMLipSync {LIPSYNC_VERSION}, GameMaker {GM_runtime_version}, os {os_type}, browser {os_browser}, compiled {code_is_compiled()}");
// a test that nobody watches must not wait at a message box
exception_unhandled_handler(function(_e) {
	show_debug_message("[GMLipSync autotest] FAIL unhandled: " + string(_e.longMessage));
	return 1;
});
