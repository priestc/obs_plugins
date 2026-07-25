#include <libobs/obs-module.h>
#include <libobs/obs-frontend-api.h>
#include <libobs/obs.h>
#include <QMainWindow>
#include <QDockWidget>
#include <QLineEdit>
#include <QPushButton>
#include <QVBoxLayout>
#include <string>
#include <cstdlib>

OBS_DECLARE_MODULE()
OBS_MODULE_AUTHOR("Chris Priest")

const int TARGET_HEIGHT = 270;
const int BORDER_PADDING = 40;

// Native UI Window Dock Panel Class
class ReactorDock : public QDockWidget {
public:
    ReactorDock(QWidget *parent = nullptr) : QDockWidget(parent) {
        setWindowTitle("YouTube Reactor Native");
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
            
            std::string cmd = "/opt/homebrew/bin/yt-dlp -f \"bestvideo[height<=1080]+bestaudio/best\" --merge-output-format mp4 -o ~/Videos/react_video.mp4 \"" + url + "\" &";
            std::system(cmd.c_str());
            input->clear();
        });
    }
};

void AlignReactorGeometry() {
    obs_source_t* video_source = obs_get_source_by_name("React_Video_Asset");
    if (!video_source) return;
    
    obs_scene_t* current_scene = obs_frontend_get_current_scene();
    obs_sceneitem_t* item = obs_scene_find_source_item(current_scene, "React_Video_Asset");
    
    if (item) {
        uint32_t raw_h = obs_source_get_height(video_source);
        if (raw_h > 0) {
            float custom_scale = (float)TARGET_HEIGHT / (float)raw_h;
            vec2 scale_factor;
            vec2_set(&scale_factor, custom_scale, custom_scale);
            obs_sceneitem_set_scale(item, &scale_factor);
            
            vec2 final_position;
            vec2_set(&final_position, 1920 - (480 + BORDER_PADDING), BORDER_PADDING);
            obs_sceneitem_set_pos(item, &final_position);
        }
    }
    
    obs_scene_release(current_scene);
    obs_source_release(video_source);
}

bool obs_module_load(void) {
    obs_frontend_add_dock_by_id("youtube_reactor_native_dock", "YouTube Reactor Native", []() {
        return new ReactorDock((QWidget*)obs_frontend_get_main_window());
    });
    return true;
}

void obs_module_unload(void) {}
