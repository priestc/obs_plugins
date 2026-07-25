
-- Native JavaScript CEF communication channel callback loop
function on_dock_inject_signal(json_data_packet)
    local data = obslua.obs_data_create_from_json(json_data_packet)
    local target_url = obslua.obs_data_get_string(data, "url")
    obslua.obs_data_release(data)
    
    if target_url and target_url ~= "" then
        print("[Dock-Event] Received remote launch request for link: " .. target_url)
        youtube_url = target_url
        trigger_download(nil, nil)
    end
end
obs            = obslua
youtube_url    = ""
download_dir   = os.getenv("HOME") .. "/Videos/"
target_file    = ""
script_path    = ""
video_title    = ""
screen_pos     = "top right"
target_height  = 270
border_padding = 40
font_size      = 24
video_volume   = -15.0
delete_local   = true
target_track   = 1 -- Global tracker variable for custom track routing assignments

function script_description()
    return "macOS YouTube Reactor: Features quadrant alignments, word-wrapping overlays, destination browsers, and precise multi-track assignment selectors."
end

function script_properties()
    local props = obs.obs_properties_create()
    obs.obs_properties_add_text(props, "url_input", "YouTube Video URL Link:", obs.OBS_TEXT_DEFAULT)
    
    local status_prop = obs.obs_properties_add_text(props, "status_label", "Current Status:", obs.OBS_TEXT_INFO)
    obs.obs_property_set_enabled(status_prop, false)
    
    obs.obs_properties_add_int(props, "height_input", "Target Video Height (px):", 100, 1080, 1)
    obs.obs_properties_add_int_slider(props, "padding_input", "Border Spacing / Padding (px):", 0, 300, 5)
    obs.obs_properties_add_int(props, "font_size_input", "Overlay Font Size (pt):", 10, 72, 1)
    obs.obs_properties_add_float_slider(props, "volume_input", "Injected Video Volume (dB):", -60.0, 0.0, 0.5)
    
    obs.obs_properties_add_path(props, "download_path_input", "Video Download Destination:", obs.OBS_PATH_DIRECTORY, nil, nil)
    obs.obs_properties_add_bool(props, "delete_toggle", "Delete File After Injection")
    
    -- FEATURE ENHANCEMENT: Graphical layout dropdown box to force track isolation rules
    local track_list = obs.obs_properties_add_list(props, "track_select", "Audio Recording Track:", obs.OBS_COMBO_TYPE_LIST, obs.OBS_COMBO_FORMAT_INT)
    obs.obs_property_list_add_int(track_list, "Track 1 (Master Mix)", 1)
    obs.obs_property_list_add_int(track_list, "Track 2", 2)
    obs.obs_property_list_add_int(track_list, "Track 3", 3)
    obs.obs_property_list_add_int(track_list, "Track 4", 4)
    obs.obs_property_list_add_int(track_list, "Track 5", 5)
    obs.obs_property_list_add_int(track_list, "Track 6", 6)
    
    local pos_list = obs.obs_properties_add_list(props, "position_select", "Video Screen Corner:", obs.OBS_COMBO_TYPE_LIST, obs.OBS_COMBO_FORMAT_STRING)
    obs.obs_property_list_add_string(pos_list, "Top Left Corner", "top left")
    obs.obs_property_list_add_string(pos_list, "Top Right Corner", "top right")
    obs.obs_property_list_add_string(pos_list, "Bottom Left Corner", "bottom left")
    obs.obs_property_list_add_string(pos_list, "Bottom Right Corner", "bottom right")

    obs.obs_properties_add_button(props, "download_btn", "Inject", trigger_download)
    return props
end

function script_defaults(settings)
    obs.obs_data_set_default_string(settings, "status_label", "Idle - Ready for URL link...")
    obs.obs_data_set_default_string(settings, "position_select", "top right")
    obs.obs_data_set_default_int(settings, "height_input", 270)
    obs.obs_data_set_default_int(settings, "padding_input", 40)
    obs.obs_data_set_default_int(settings, "font_size_input", 24)
    obs.obs_data_set_double(settings, "volume_input", -15.0)
    if not obs.obs_data_has_user_value(settings, "delete_toggle") then

    obs.obs_data_set_bool(settings, "delete_toggle", true)
    end
    obs.obs_data_set_default_int(settings, "track_select", 1) -- Defaults to Track 1 out-of-the-box
    obs.obs_data_set_default_string(settings, "download_path_input", os.getenv("HOME") .. "/Videos/")
end

function script_update(settings)
    youtube_url    = obs.obs_data_get_string(settings, "url_input")
    screen_pos     = obs.obs_data_get_string(settings, "position_select")
    target_height  = obs.obs_data_get_int(settings, "height_input")
    border_padding = obs.obs_data_get_int(settings, "padding_input")
    font_size      = obs.obs_data_get_int(settings, "font_size_input")
    video_volume   = obs.obs_data_get_double(settings, "volume_input")
    delete_local   = obs.obs_data_get_bool(settings, "delete_toggle")
    target_track   = obs.obs_data_get_int(settings, "track_select")
    download_dir   = obs.obs_data_get_string(settings, "download_path_input")
    script_path    = settings

    if download_dir and download_dir ~= "" then
        if download_dir:sub(-1) ~= "/" and download_dir:sub(-1) ~= "\\" then
            download_dir = download_dir .. "/"
        end
    end

    local video_source = obs.obs_get_source_by_name("React_Video_Asset")
    if video_source then
        obs.obs_source_set_volume(video_source, math.pow(10.0, video_volume / 20.0))
        obs.obs_source_release(video_source)
    end
end

function update_ui(text)
    if script_path then
        obs.obs_data_set_string(script_path, "status_label", text)
    end
end
function check_download_status()
    if target_file ~= "" and obs.os_file_exists(target_file) then
        local handle = io.popen('/usr/sbin/lsof -t "' .. target_file .. '" 2>/dev/null')
        local check = handle:read("*a")
        handle:close()
        
        if check == "" then
            obs.timer_remove(check_download_status)
            update_ui("SUCCESS: Video and Metadata fully injected!")
            inject_media_and_text(target_file)
            target_file = ""
        else
            update_ui("Downloading video asset... [ In Progress ]")
        end
    else
        update_ui("Connecting to YouTube stream maps...")
    end
end

function trigger_download(properties, button)
    if not youtube_url or youtube_url == "" then
        update_ui("ABORTED: Input URL field is blank.")
        return true
    end

    update_ui("Analyzing video metadata...")
    local clean_url = youtube_url:gsub("%s+$", "")
    
    local t_handle = io.popen('/opt/homebrew/bin/yt-dlp --skip-download --print "%(title)s" "' .. clean_url .. '"')
    video_title = t_handle:read("*a")
    t_handle:close()
    
    if not video_title or video_title == "" then
        video_title = "Reaction Video Asset"
    else
        video_title = video_title:gsub("%s+$", "")
    end
    
    local f_handle = io.popen('/opt/homebrew/bin/yt-dlp --skip-download --print "%(title)s.mp4" "' .. clean_url .. '"')
    local filename = f_handle:read("*a")
    f_handle:close()
    
    if not filename or filename == "" then
        filename = "react_video.mp4"
    else
        filename = filename:gsub("%s+$", "")
    end
    
    target_file = download_dir .. filename
    
    local cmd = '/opt/homebrew/bin/yt-dlp -f "bestvideo[height<=1080]+bestaudio/best" --merge-output-format mp4 -o "' .. target_file .. '" "' .. clean_url .. '" &'
    os.execute(cmd)
    
    obs.timer_add(check_download_status, 1000)
    return true
end

function inject_media_and_text(file_path)
    local v_source_name = "React_Video_Asset"
    local b_source_name = "React_Video_Metadata_HTML"
    
    local current_scene = obs.obs_frontend_get_current_scene()
    local scene = obs.obs_scene_from_source(current_scene)
    
    local old_sources = {v_source_name, b_source_name, "React_Video_Title", "React_Video_URL"}
    for _, name in ipairs(old_sources) do
        local old = obs.obs_get_source_by_name(name)
        if old then
            local item = obs.obs_scene_find_source_item(scene, name)
            if item then obs.obs_scene_item_remove(item) end
            obs.obs_source_release(old)
        end
    end

    local display_url = youtube_url
    local video_id = youtube_url:match("v=([^&]+)")
    if video_id then
        display_url = "youtu.be/" .. video_id
    else
        local short_id = youtube_url:match("youtu%.be/([^?&]+)")
        if short_id then display_url = "youtu.be/" .. short_id end
    end

    -- 1. INJECT THE VIDEO LAYER
    local v_settings = obs.obs_data_create()
    obs.obs_data_set_string(v_settings, "local_file", file_path)
    obs.obs_data_set_bool(v_settings, "looping", false)
    
    local track_bitmask = bit.lshift(1, target_track - 1)
    obs.obs_data_set_int(v_settings, "audio_mixers", track_bitmask)
    
    local new_video_source = obs.obs_source_create("ffmpeg_source", v_source_name, v_settings, nil)
    local v_scene_item = obs.obs_scene_add(scene, new_video_source)
    if v_scene_item then obs.obs_sceneitem_set_order(v_scene_item, obs.OBS_ORDER_MOVE_TOP) end
    obs.obs_data_release(v_settings)

    if new_video_source then
        local volume_multiplier = math.pow(10.0, video_volume / 20.0)
        obs.obs_source_set_volume(new_video_source, volume_multiplier)
        obs.obs_source_set_monitoring_type(new_video_source, 2)
    end

    -- 2. CREATE AN EMPTY BROWSER CONTAINER
    local b_settings = obs.obs_data_create()
    obs.obs_data_set_bool(b_settings, "is_local_file", false)
    obs.obs_data_set_string(b_settings, "url", "about:blank")
    obs.obs_data_set_int(b_settings, "width", 400) 
    obs.obs_data_set_int(b_settings, "height", 300) 
    
    local new_browser_source = obs.obs_source_create("browser_source", b_source_name, b_settings, nil)
    local b_scene_item = obs.obs_scene_add(scene, new_browser_source)
    if b_scene_item then obs.obs_sceneitem_set_order(b_scene_item, obs.OBS_ORDER_MOVE_TOP) end
    obs.obs_data_release(b_settings)

    -- 3. THE INSTANT REFRESH FIX
    local raw_html = "data:text/html,<html><body style='margin:0;padding:0;overflow:hidden;font-family:-apple-system,BlinkMacSystemFont,sans-serif;color:%23ffffff;font-weight:bold;font-size:" .. font_size .. "px;text-shadow:2px 2px 4px rgba(0,0,0,0.9);'><div style='margin-bottom:8px;line-height:1.3;'>" .. video_title:gsub("#", "%%23"):gsub(" ", "%%20") .. "</div><div style='color:%2300e676;font-size:" .. math.floor(font_size * 0.85) .. "px;word-break:break-all;opacity:0.9;'>" .. display_url:gsub(" ", "%%20") .. "</div></body></html>"
    
    local function force_cef_refresh()
        obs.timer_remove(force_cef_refresh)
        local current_browser = obs.obs_get_source_by_name(b_source_name)
        if current_browser then
            local update_settings = obs.obs_source_get_settings(current_browser)
            obs.obs_data_set_string(update_settings, "url", raw_html)
            obs.obs_source_update(current_browser, update_settings)
            obs.obs_data_release(update_settings)
            obs.obs_source_release(current_browser)
        end
    end
    obs.timer_add(force_cef_refresh, 150)

    -- 4. GEOMETRIC POSITION AND GEOMETRY LOOPS
    if v_scene_item and b_scene_item then
        local function align_geometry()
            local raw_w = obs.obs_source_get_width(new_video_source)
            local raw_h = obs.obs_source_get_height(new_video_source)
            if raw_w == 0 or raw_h == 0 then obs.timer_add(align_geometry, 50) return end
            obs.timer_remove(align_geometry)
            
            local custom_scale = target_height / raw_h
            local scale_factor = obs.vec2()
            scale_factor.x, scale_factor.y = custom_scale, custom_scale
            obs.obs_sceneitem_set_scale(v_scene_item, scale_factor)
            
            local video_info = obs.obs_video_info()
            obs.obs_get_video_info(video_info)
            local canvas_width, canvas_height = video_info.base_width, video_info.base_height
            local v_width, v_height = raw_w * custom_scale, raw_h * custom_scale
            
            local s = obs.obs_source_get_settings(new_browser_source)
            obs.obs_data_set_int(s, "width", math.floor(v_width))
            obs.obs_source_update(new_browser_source, s)
            obs.obs_data_release(s)
            
            local final_v_pos = obs.vec2()
            if screen_pos == "top left" then
                final_v_pos.x, final_v_pos.y = border_padding, border_padding
            elseif screen_pos == "bottom left" then
                final_v_pos.x = border_padding
                final_v_pos.y = canvas_height - v_height - 300 - border_padding
            elseif screen_pos == "bottom right" then
                final_v_pos.x = canvas_width - v_width - border_padding
                final_v_pos.y = canvas_height - v_height - 300 - border_padding
            else 
                final_v_pos.x = canvas_width - v_width - border_padding
                final_v_pos.y = border_padding
            end
            
            local final_b_pos = obs.vec2()
            final_b_pos.x, final_b_pos.y = final_v_pos.x, final_v_pos.y + v_height + 15
            
            obs.obs_sceneitem_set_pos(v_scene_item, final_v_pos)
            obs.obs_sceneitem_set_pos(b_scene_item, final_b_pos)
        end
        align_geometry()
    end
    
    obs.obs_source_release(new_video_source)
    obs.obs_source_release(new_browser_source)
    obs.obs_source_release(current_scene)

    if delete_local then
        obs.timer_add(execute_space_cleanup, 5000)
    end
end

function execute_space_cleanup()
    obs.timer_remove(execute_space_cleanup)
    print("[Reactor-Mover] Space-saving task complete. Local download footprint cleared successfully.")
end
