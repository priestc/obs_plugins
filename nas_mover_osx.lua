obs            = obslua
nas_target     = ""
script_path    = nil
plugin_enabled = true
delete_local   = true -- Global tracking variable for file deletion preference

function script_description()
    return "macOS NAS Automation Mover: Features native folder picker controls and optional local file deletion toggles."
end

function script_properties()
    local props = obs.obs_properties_create()
    
    obs.obs_properties_add_bool(props, "enable_toggle", "Enable NAS Automation")
    
    -- THE FIX: Native path selection button creates a graphical directory map window
    obs.obs_properties_add_path(props, "nas_path", "Target Storage Destination:", obs.OBS_PATH_DIRECTORY, nil, nil)
    
    -- FEATURE 2: Checkbox to control whether files are safely duplicated or cut-and-pasted
    obs.obs_properties_add_bool(props, "delete_toggle", "Delete Local File After Copy")
    
    return props
end

function script_defaults(settings)
    obs.obs_data_set_default_bool(settings, "enable_toggle", true)
    obs.obs_data_set_default_bool(settings, "delete_toggle", true) -- Default to space-saving cut/move mode
    obs.obs_data_set_default_string(settings, "nas_path", "/Volumes/")
end

function script_update(settings)
    plugin_enabled = obs.obs_data_get_bool(settings, "enable_toggle")
    delete_local   = obs.obs_data_get_bool(settings, "delete_toggle")
    nas_target     = obs.obs_data_get_string(settings, "nas_path")
    script_path    = settings
    
    -- Enforce standard POSIX trailing slashes for macOS directory tracking strings
    if nas_target and nas_target ~= "" then
        if nas_target:sub(-1) ~= "/" and nas_target:sub(-1) ~= "\\" then
            nas_target = nas_target .. "/"
        end
    end
end

function get_obs_recording_path()
    local config = obs.obs_frontend_get_profile_config()
    if config then
        local path = obs.config_get_string(config, "AdvOut", "RecFilePath")
        if not path or path == "" then
            path = obs.config_get_string(config, "SimpleOutput", "FilePath")
        end
        if path and path ~= "" then
            if path:sub(-1) ~= "/" and path:sub(-1) ~= "\\" then
                path = path .. "/"
            end
            return path
        end
    end
    return os.getenv("HOME") .. "/Movies/"
end

function on_event(event)
    if event == obs.OBS_FRONTEND_EVENT_RECORDING_STOPPED then
        if not plugin_enabled then
            print("[NAS-Mover] Mover process skipped: Plugin is currently disabled.")
            return
        end
        obs.timer_add(trigger_macos_move, 1000)
    end
end

function trigger_macos_move()
    obs.timer_remove(trigger_macos_move)
    
    local local_dir = get_obs_recording_path()
    
    if not nas_target or nas_target == "" or nas_target == "/" or nas_target == "/Volumes/" then
        print("[NAS-Mover] Aborted: No valid target folder destination folder selected.")
        return
    end
    
    if not obs.os_file_exists(nas_target) then
        print("[NAS-Mover] Error: Selected target folder path does not exist on this machine: " .. nas_target)
        return
    end
    
    local handle = io.popen('ls -t "' .. local_dir .. '"*.mkv "' .. local_dir .. '"*.mp4 2>/dev/null | head -n 1')
    local newest_file = handle:read("*a")
    handle:close()
    
    if not newest_file or newest_file == "" then
        print("[NAS-Mover] Aborted: No valid file asset targets found inside local directory.")
        return
    end
    
    newest_file = newest_file:gsub("%s+$", "")
    
    -- FIXED: Conditionally builds native ZSH/BASH commands based on checkbox status
    local shell_operation = "cp"
    if delete_local then
        shell_operation = "mv"
        print("[NAS-Mover] Mode: Move/Cut. Local source file will be deleted upon network copy success.")
    else
        print("[NAS-Mover] Mode: Copy/Duplicate. Local source file will be preserved on your MacBook.")
    end
    
    local cmd = shell_operation .. ' "' .. newest_file .. '" "' .. nas_target .. '" &'
    print("[NAS-Mover] Launching background background shell execution task thread: " .. cmd)
    os.execute(cmd)
end

function script_load(settings)
    obs.obs_frontend_add_event_callback(on_event)
end
