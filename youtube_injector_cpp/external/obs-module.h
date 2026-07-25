#ifndef OBS_MODULE_H
#define OBS_MODULE_H

#include <stddef.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

typedef struct obs_module obs_module_t;

#define OBS_DECLARE_MODULE() \
    extern "C" EXPORT obs_module_t *obs_current_module(void);

#ifndef EXPORT
#define EXPORT __attribute__((visibility("default")))
#endif

extern EXPORT bool obs_frontend_add_dock_by_id(const char *id, const char *title, void *(*create_cb)(void*));
extern EXPORT void *obs_frontend_get_main_window(void);

typedef struct obs_source obs_source_t;
typedef struct obs_scene  obs_scene_t;
typedef struct obs_sceneitem obs_sceneitem_t;

struct vec2 {
    float x;
    float y;
};

static inline void vec2_set(struct vec2 *v, float x, float y) {
    v->x = x;
    v->y = y;
}

extern EXPORT obs_source_t *obs_get_source_by_name(const char *name);
extern EXPORT obs_source_t *obs_frontend_get_current_scene(void);
extern EXPORT obs_scene_t *obs_scene_from_source(const obs_source_t *source);

// GUARANTEED PUBLIC EXPORT: Enumerates scene items using a standard callback function pointer
extern EXPORT void obs_scene_enum_items(obs_scene_t *scene, bool (*callback)(obs_scene_t*, obs_sceneitem_t*, void*), void *param);
extern EXPORT obs_source_t *obs_sceneitem_get_source(const obs_sceneitem_t *item);
extern EXPORT const char *obs_source_get_name(const obs_source_t *source);

extern EXPORT uint32_t obs_source_get_height(const obs_source_t *source);
extern EXPORT void obs_sceneitem_set_scale(obs_sceneitem_t *item, const struct vec2 *scale);
extern EXPORT void obs_sceneitem_set_pos(obs_sceneitem_t *item, const struct vec2 *pos);
extern EXPORT void obs_source_release(obs_source_t *source);

#ifdef __cplusplus
}
#endif

#endif // OBS_MODULE_H
