obs          = obslua
nas_path     = ""
delete_local = false

function script_description()
    return "Universal Linux NAS copy tool supporting all video formats."
end

function script_properties()
    local props = obs.obs_properties_create()
    obs.obs_properties_add_path(props, "nas_path", "NAS Destination Folder:", obs.OBS_PATH_DIRECTORY, nil, nil)
    obs.obs_properties_add_bool(props, "delete_local", "Delete local copy after transfer")
    return props
end

function script_update(settings)
    nas_path     = obs.obs_data_get_string(settings, "nas_path")
    delete_local = obs.obs_data_get_bool(settings, "delete_local")
end

function log_message(text)
    obs.script_log(obs.LOG_INFO, "[NAS_SCRIPT] " .. tostring(text))
end

function move_file()
    log_message("== EXECUTING BACKUP STRIP SEQUENCE ==")
    
    local profile_settings = obs.obs_frontend_get_profile_config()
    if not profile_settings then
        log_message("ERROR: Could not fetch frontend profile configurations.")
        return
    end
    
    local local_path = obs.config_get_string(profile_settings, "AdvOut", "RecFilePath")
    if not local_path or local_path == "" then
        local_path = obs.config_get_string(profile_settings, "SimpleOutput", "FilePath")
    end
    if not local_path or local_path == "" then
        local_path = os.getenv("HOME") .. "/Videos"
    end
    
    log_message("Target folder identified: " .. tostring(local_path))
    
    -- FIX: Scans for the absolute newest file of ANY type in the folder, filtering out directories
    local cmd_scan = 'find "' .. local_path .. '" -maxdepth 1 -type f -printf "%T+ %p\\n" | sort -r | head -n 1 | cut -d" " -f2-'
    local handle = io.popen(cmd_scan)
    local newest_file = handle:read("*a")
    handle:close()
    
    if not newest_file or newest_file == "" then
        log_message("SCAN FAULT: No files found inside targeted zone.")
        return
    end
    
    newest_file = newest_file:gsub("%s+$", "")
    log_message("Newest file selected for transfer: " .. newest_file)
    
    if nas_path == "" then
        log_message("ERROR: NAS network path configuration field is empty.")
        return
    end
    
    local filename = newest_file:match("^.+/(.+)$") or "recording_video"
    local destination_file = nas_path .. "/" .. filename
    log_message("Target transmission mapping: " .. destination_file)
    
    local cmd_copy = 'cp "' .. newest_file .. '" "' .. destination_file .. '"'
    log_message("Sending copy instruction payload to Linux system...")
    
    local exit_success = os.execute(cmd_copy)
    
    if exit_success then
        log_message("SUCCESS: File successfully mirrored to NAS share container!")
        if delete_local then
            log_message("Purging local footprint: " .. newest_file)
            os.remove(newest_file)
        end
    else
        log_message("OS ERROR: Linux file copy command failed or path is write-protected.")
    end
end

function on_event(event)
    if event == obs.OBS_FRONTEND_EVENT_RECORDING_STOPPED then
        log_message("Recording stop event captured. Queuing delayed upload mechanism...")
        obs.timer_add(move_file_delayed, 2500)
    end
end

function move_file_delayed()
    obs.timer_remove(move_file_delayed)
    log_message("Delay block complete. Initializing main transmission logic.")
    move_file()
end

function script_load(settings)
    obs.obs_frontend_add_event_callback(on_event)
    log_message("==============================================")
    log_message("BOOT SEQUENCE COMPLETE: Universal format engine active.")
    log_message("==============================================")
end

