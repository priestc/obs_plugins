#include "obs-module.h"
#include <QtWidgets/QMainWindow>
#include <QtWidgets/QDockWidget>
#include <QtWidgets/QLineEdit>
#include <QtWidgets/QPushButton>
#include <QtWidgets/QVBoxLayout>
#include <QtWidgets/QMessageBox> // THE POPUP INCLUDE: Native Qt modal alert dialog window
#include <string>
#include <cstdlib>
#include <cstring>

#ifndef obs_module_text
#define obs_module_text(val) val
#endif

extern "C" {
    obs_module_t *obs_current_module_ptr = nullptr;
    
    EXPORT void obs_module_set_pointer(obs_module_t *module) {
        obs_current_module_ptr = module;
    }
    
    EXPORT obs_module_t *obs_current_module(void) {
        return obs_current_module_ptr;
    }
    
    EXPORT const char *obs_module_ver(void) {
        return "1.0.0";
    }
    
    EXPORT const char *obs_module_name(void) {
        return "YouTube Injector";
    }
    
    EXPORT const char *obs_module_description(void) {
        return "Native C++ YouTube Video Loader and Canvas Auto-Aligner";
    }
}

const int TARGET_HEIGHT = 270;
const int BORDER_PADDING = 40;

class YouTubeInjectorDock : public QDockWidget {
public:
    YouTubeInjectorDock(QWidget *parent = nullptr) : QDockWidget(parent) {
        setWindowTitle("YouTube Injector");
        setObjectName("youtube_injector_native_dock");
        
        QWidget *widget = new QWidget(this);
        QVBoxLayout *layout = new QVBoxLayout(widget);
        layout->setContentsMargins(6, 6, 6, 6);
        layout->setSpacing(6);
        
        QLineEdit *input = new QLineEdit(widget);
        input->setPlaceholderText("Paste YouTube URL link here...");
        
        QPushButton *button = new QPushButton("Inject to Canvas", widget);
        
        layout->addWidget(input);
        layout->addWidget(button);
        setWidget(widget);
        
        QObject::connect(button, &QPushButton::clicked, [input]() {
            std::string url = input->text().toStdString();
            if (url.empty()) return;
            
            std::string cmd = "/opt/homebrew/bin/yt-dlp -f \"bestvideo[height<=1080]+bestaudio/best\" --merge-output-format mp4 -o ~/Videos/inject_video.mp4 \"" + url + "\" &";
            std::system(cmd.c_str());
            input->clear();
        });
    }
};

struct AlignmentContext {
    obs_source_t* target_video_source;
    bool found;
};

static bool EnumItemsCallback(obs_scene_t *scene, obs_sceneitem_t *item, void *param) {
    AlignmentContext *context = (AlignmentContext*)param;
    obs_source_t *item_source = obs_sceneitem_get_source(item);
    const char *name = obs_source_get_name(item_source);
    
    if (name && std::strcmp(name, "Injected_Video_Asset") == 0) {
        uint32_t raw_h = obs_source_get_height(context->target_video_source);
        if (raw_h > 0) {
            float custom_scale = (float)TARGET_HEIGHT / (float)raw_h;
            vec2 scale_factor;
            vec2_set(&scale_factor, custom_scale, custom_scale);
            obs_sceneitem_set_scale(item, &scale_factor);
            
            vec2 final_position;
            vec2_set(&final_position, 1920 - (480 + BORDER_PADDING), BORDER_PADDING);
            obs_sceneitem_set_pos(item, &final_position);
        }
        context->found = true;
        return false;
    }
    return true;
}

void AlignVideoGeometry() {
    obs_source_t* video_source = obs_get_source_by_name("Injected_Video_Asset");
    if (!video_source) return;
    
    obs_source_t* current_scene_source = obs_frontend_get_current_scene();
    if (current_scene_source) {
        obs_scene_t* scene = obs_scene_from_source(current_scene_source);
        if (scene) {
            AlignmentContext context = { video_source, false };
            obs_scene_enum_items(scene, EnumItemsCallback, &context);
        }
        obs_source_release(current_scene_source);
    }
    obs_source_release(video_source);
}

static QWidget* CreateYouTubeInjectorDockInstance(void* parent) {
    return new YouTubeInjectorDock((QWidget*)parent);
}

extern "C" {
    EXPORT bool obs_module_load(void) {
        QMainWindow *main_window = (QMainWindow*)obs_frontend_get_main_window();
        YouTubeInjectorDock *dock = new YouTubeInjectorDock(main_window);
        obs_frontend_add_dock_by_id("youtube_injector_native_dock", "YouTube Injector", dock);
        
        // THE SUCCESS CONFIRMATION POPUP: Fires a blocking visual confirmation box instantly on module init
        QMessageBox::information(main_window, "YouTube Injector Status", "Plugin loaded successfully inside memory registers!");
        
        return true;
    }
    
    EXPORT void obs_module_unload(void) {}
}
