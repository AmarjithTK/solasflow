#include "my_application.h"

#include <stdlib.h>

#include <flutter_linux/flutter_linux.h>
#ifdef GDK_WINDOWING_X11
#include <gdk/gdkx.h>
#endif

#include "flutter/generated_plugin_registrant.h"

#include <libappindicator/app-indicator.h>

// The window starts at 400x711 logical pixels and cannot shrink below that
// lower limit (GTK geometry hints use DPI-independent logical pixels).
// There is no maximum size, aspect-ratio lock, or manual positioning: the
// window grows/resizes freely and placement is left to the compositor/user.

struct _MyApplication {
  GtkApplication parent_instance;
  char** dart_entrypoint_arguments;
  GtkWindow* window;
  FlMethodChannel* desktop_channel;
  GCancellable* quit_cancellable;
  GtkStatusIcon* status_icon;
  AppIndicator* app_indicator;
  GtkWidget* tray_menu;
  gboolean background_enabled;
  gboolean always_on_top;
  gboolean iconified;
  gboolean quit_requested;
  gboolean quitting;
  gboolean daemon_mode;
  gboolean is_daemon_process;
  gboolean ui_only_mode;
  gboolean start_hidden;
  gboolean hide_after_first_frame;
  gboolean window_needs_size;
  GtkWidget* header_bar;
  gboolean compact_mode;
  gboolean compact_saved_decorated;
  gboolean compact_saved_maximized;
  gboolean compact_saved_fullscreen;
  gint compact_saved_x;
  gint compact_saved_y;
  gint compact_saved_width;
  gint compact_saved_height;
  gboolean normal_geometry_valid;
  gint normal_x;
  gint normal_y;
  gint normal_width;
  gint normal_height;
  guint compact_move_source;
  gint compact_target_x;
  gint compact_target_y;
  guint restore_state_source;
  gboolean suppress_normal_tracking;
  guint resume_tracking_source;
};

G_DEFINE_TYPE(MyApplication, my_application, GTK_TYPE_APPLICATION)

static void quit_application(MyApplication* self);
static void request_quit(MyApplication* self);

static gboolean window_hidden(MyApplication* self) {
  return self->window != nullptr &&
         (!gtk_widget_get_visible(GTK_WIDGET(self->window)) || self->iconified);
}

// Minimum size only (400x711 logical pixel lower limit, i.e. the 400:711
// aspect at the minimum point). GDK_HINT_ASPECT would constrain every resize, not just the
// lower bound, so aspect locking is intentionally ignored; no maximum or
// gravity hints are set and the window can grow and be placed freely.
static void apply_minimum_window_size(GtkWindow* window) {
  GdkGeometry hints = {};
  hints.min_width = 400;
  hints.min_height = 711;
  gtk_window_set_geometry_hints(window, nullptr, &hints, GDK_HINT_MIN_SIZE);
}

static void launch_ui_process(MyApplication* self);

static gboolean daemon_service_running() {
  const gchar* xdg = g_getenv("XDG_DATA_HOME");
  const gchar* home = g_getenv("HOME");
  g_autofree gchar* base = nullptr;
  if (xdg != nullptr && xdg[0] != '\0') {
    base = g_strdup(xdg);
  } else {
    base = g_strdup_printf("%s/.local/share", home != nullptr ? home : "/tmp");
  }
  g_autofree gchar* pid_path =
      g_build_filename(base, "solasflow_runtime", "daemon.pid", nullptr);
  g_autofree gchar* contents = nullptr;
  gsize length = 0;
  if (!g_file_get_contents(pid_path, &contents, &length, nullptr)) {
    return FALSE;
  }
  const gint pid = atoi(contents);
  if (pid <= 0) return FALSE;
  g_autofree gchar* proc_dir = g_strdup_printf("/proc/%d", pid);
  return g_file_test(proc_dir, G_FILE_TEST_IS_DIR);
}

static void show_window(MyApplication* self) {
  if (self->window == nullptr || self->quitting) {
    return;
  }
  if (self->daemon_mode) {
    launch_ui_process(self);
    return;
  }
  if (!self->compact_mode &&
      (self->hide_after_first_frame || self->window_needs_size)) {
    // The daemon startup maps a transparent 1x1 frame only to start Flutter;
    // restore a normal usable default size on first presentation.
    self->hide_after_first_frame = FALSE;
    self->start_hidden = FALSE;
    self->window_needs_size = FALSE;
    gtk_widget_set_opacity(GTK_WIDGET(self->window), 1.0);
    gtk_window_set_skip_taskbar_hint(self->window, FALSE);
    gtk_window_set_skip_pager_hint(self->window, FALSE);
    apply_minimum_window_size(self->window);
    gtk_window_resize(self->window, 400, 711);
  }
  g_message("[UI] Presenting desktop window");
  gtk_widget_show(GTK_WIDGET(self->window));
  gtk_window_deiconify(self->window);
  gtk_window_present(self->window);
}

static void launch_ui_process(MyApplication* self) {
  g_autofree gchar* executable =
      g_file_read_link("/proc/self/exe", nullptr);
  if (executable == nullptr) {
    g_warning("[ERROR] Unable to resolve Solas Flow executable for UI launch");
    return;
  }
  const gchar* argv[] = {executable, nullptr};
  gchar** inherited_env = g_get_environ();
  gchar** clean_env = g_environ_unsetenv(inherited_env, "SOLASFLOW_DAEMON");
  gboolean launched = g_spawn_async(nullptr, const_cast<gchar**>(argv),
                                    clean_env, G_SPAWN_DEFAULT, nullptr,
                                    nullptr, nullptr, nullptr);
  if (!launched) {
    g_warning("[ERROR] Unable to spawn Solas Flow UI process");
  } else {
    g_message("[UI] Launching Solas Flow UI process");
  }
  // g_environ_unsetenv mutates in place and returns the same array when the
  // variable exists; free each distinct environment allocation exactly once.
  g_strfreev(clean_env);
  if (clean_env != inherited_env) {
    g_strfreev(inherited_env);
  }
}

// The StatusNotifierItem (AppIndicator) path works on KDE Wayland; the legacy
// GTK tray icon remains as an X11 fallback when no StatusNotifierWatcher runs.
// Application activation remains a recovery path when there is no tray host.
#pragma GCC diagnostic push
#pragma GCC diagnostic ignored "-Wdeprecated-declarations"
static gboolean tray_visible(MyApplication* self) {
  return !self->quitting &&
         (self->daemon_mode || self->background_enabled || window_hidden(self));
}

static void update_tray_visibility(MyApplication* self) {
  const gboolean visible = tray_visible(self);
  if (self->app_indicator != nullptr) {
    app_indicator_set_status(
        self->app_indicator,
        visible ? APP_INDICATOR_STATUS_ACTIVE : APP_INDICATOR_STATUS_PASSIVE);
  }
  if (self->status_icon != nullptr) {
    gtk_status_icon_set_visible(self->status_icon, visible);
  }
}

static gboolean has_status_notifier_watcher() {
  g_autoptr(GDBusConnection) connection =
      g_bus_get_sync(G_BUS_TYPE_SESSION, nullptr, nullptr);
  if (connection == nullptr) return FALSE;
  g_autoptr(GVariant) reply = g_dbus_connection_call_sync(
      connection, "org.freedesktop.DBus", "/org/freedesktop/DBus",
      "org.freedesktop.DBus", "NameHasOwner",
      g_variant_new("(s)", "org.kde.StatusNotifierWatcher"),
      G_VARIANT_TYPE("(b)"), G_DBUS_CALL_FLAGS_NONE, 500, nullptr, nullptr);
  if (reply == nullptr) return FALSE;
  gboolean has_owner = FALSE;
  g_variant_get(reply, "(b)", &has_owner);
  return has_owner;
}

static void tray_open_cb(GtkMenuItem* item, MyApplication* self) {
  if (self->daemon_mode) {
    launch_ui_process(self);
  } else {
    show_window(self);
  }
}

static void tray_quit_cb(GtkMenuItem* item, MyApplication* self) {
  request_quit(self);
}

static void tray_activate_cb(GtkStatusIcon* icon, MyApplication* self) {
  if (self->daemon_mode) {
    launch_ui_process(self);
  } else {
    show_window(self);
  }
}

static void tray_popup_cb(GtkStatusIcon* icon,
                          guint button,
                          guint32 activate_time,
                          MyApplication* self) {
  gtk_menu_popup(GTK_MENU(self->tray_menu), nullptr, nullptr,
                 gtk_status_icon_position_menu, icon, button, activate_time);
}

static void create_tray(MyApplication* self) {
  if (self->ui_only_mode) return;
  const gchar* icon_name =
      gtk_icon_theme_has_icon(gtk_icon_theme_get_default(), "solasflow")
          ? "solasflow"
          : "appointment-soon";

  self->tray_menu = gtk_menu_new();
  g_object_ref_sink(self->tray_menu);
  GtkWidget* open_item = gtk_menu_item_new_with_label("Open");
  GtkWidget* quit_item = gtk_menu_item_new_with_label("Quit");
  gtk_menu_shell_append(GTK_MENU_SHELL(self->tray_menu), open_item);
  gtk_menu_shell_append(GTK_MENU_SHELL(self->tray_menu), quit_item);
  g_signal_connect(open_item, "activate", G_CALLBACK(tray_open_cb), self);
  g_signal_connect(quit_item, "activate", G_CALLBACK(tray_quit_cb), self);
  gtk_widget_show_all(self->tray_menu);

  if (has_status_notifier_watcher()) {
    self->app_indicator =
        app_indicator_new(APPLICATION_ID, icon_name,
                          APP_INDICATOR_CATEGORY_APPLICATION_STATUS);
    if (self->app_indicator != nullptr) {
      app_indicator_set_title(self->app_indicator, "Solas Flow");
      app_indicator_set_menu(self->app_indicator,
                             GTK_MENU(self->tray_menu));
      app_indicator_set_status(self->app_indicator,
                               APP_INDICATOR_STATUS_PASSIVE);
      g_message("[STATE] Desktop tray using StatusNotifierItem");
      return;
    }
  }

#ifdef GDK_WINDOWING_X11
  if (!GDK_IS_X11_DISPLAY(gdk_display_get_default())) {
    return;
  }
#else
  return;
#endif
  self->status_icon = gtk_status_icon_new_from_icon_name(icon_name);
  gtk_status_icon_set_title(self->status_icon, "Solas Flow");
  gtk_status_icon_set_tooltip_text(self->status_icon, "Solas Flow");
  gtk_status_icon_set_visible(self->status_icon, FALSE);
  g_signal_connect(self->status_icon, "activate", G_CALLBACK(tray_activate_cb),
                   self);
  g_signal_connect(self->status_icon, "popup-menu", G_CALLBACK(tray_popup_cb),
                   self);
  g_message("[STATE] Desktop tray using legacy X11 status icon");
}

static void clear_tray(MyApplication* self) {
  if (self->app_indicator != nullptr) {
    app_indicator_set_status(self->app_indicator,
                             APP_INDICATOR_STATUS_PASSIVE);
    g_clear_object(&self->app_indicator);
  }
  if (self->status_icon != nullptr) {
    gtk_status_icon_set_visible(self->status_icon, FALSE);
    g_clear_object(&self->status_icon);
  }
  if (self->tray_menu != nullptr) {
    gtk_widget_destroy(self->tray_menu);
    g_clear_object(&self->tray_menu);
  }
}
#pragma GCC diagnostic pop

static void visibility_changed_cb(GtkWidget* window, MyApplication* self) {
  g_message("[STATE] Desktop window hidden=%s",
            window_hidden(self) ? "true" : "false");
  update_tray_visibility(self);
  if (self->desktop_channel != nullptr && !self->quitting) {
    g_autoptr(FlValue) hidden = fl_value_new_bool(window_hidden(self));
    fl_method_channel_invoke_method(self->desktop_channel, "visibilityChanged",
                                   hidden, nullptr, nullptr, nullptr);
  }
}

static gboolean window_state_cb(GtkWidget* window,
                                GdkEventWindowState* event,
                                MyApplication* self) {
  if ((event->changed_mask & GDK_WINDOW_STATE_ICONIFIED) != 0) {
    self->iconified =
        (event->new_window_state & GDK_WINDOW_STATE_ICONIFIED) != 0;
    visibility_changed_cb(window, self);
  }
  return FALSE;
}

// GTK exposes no "restore geometry" getter while a window is maximized or
// fullscreen, but ultra-small mode must return the window to its real normal
// bounds before maximizing/fullscreening again. Track the last normal bounds.
static gboolean window_configure_cb(GtkWidget* widget,
                                    GdkEventConfigure* event,
                                    MyApplication* self) {
  if (self->compact_mode || self->suppress_normal_tracking ||
      self->window == nullptr || !gtk_widget_get_mapped(widget)) {
    return FALSE;
  }
  GdkWindow* gdk_window = gtk_widget_get_window(widget);
  if (gdk_window == nullptr) return FALSE;
  GdkWindowState state = gdk_window_get_state(gdk_window);
  if ((state & (GDK_WINDOW_STATE_MAXIMIZED |
                GDK_WINDOW_STATE_FULLSCREEN |
                GDK_WINDOW_STATE_TILED |
                GDK_WINDOW_STATE_ICONIFIED)) != 0) {
    return FALSE;
  }
  gint x = 0;
  gint y = 0;
  gint width = 0;
  gint height = 0;
  gtk_window_get_position(self->window, &x, &y);
  gtk_window_get_size(self->window, &width, &height);
  if (width > 0 && height > 0) {
    self->normal_x = x;
    self->normal_y = y;
    self->normal_width = width;
    self->normal_height = height;
    self->normal_geometry_valid = TRUE;
  }
  return FALSE;
}

static void clear_desktop_channel(MyApplication* self) {
  if (self->quit_cancellable != nullptr) {
    g_cancellable_cancel(self->quit_cancellable);
    g_clear_object(&self->quit_cancellable);
  }
  if (self->desktop_channel != nullptr) {
    fl_method_channel_set_method_call_handler(self->desktop_channel, nullptr,
                                             nullptr, nullptr);
    g_clear_object(&self->desktop_channel);
  }
}

static void window_destroy_cb(GtkWidget* window, MyApplication* self) {
  self->window = nullptr;
  self->header_bar = nullptr;
  self->compact_mode = FALSE;
  self->normal_geometry_valid = FALSE;
  if (self->compact_move_source != 0) {
    g_source_remove(self->compact_move_source);
    self->compact_move_source = 0;
  }
  if (self->restore_state_source != 0) {
    g_source_remove(self->restore_state_source);
    self->restore_state_source = 0;
  }
  if (self->resume_tracking_source != 0) {
    g_source_remove(self->resume_tracking_source);
    self->resume_tracking_source = 0;
  }
  self->suppress_normal_tracking = FALSE;
  clear_desktop_channel(self);
}

static void quit_application(MyApplication* self) {
  if (self->quitting) {
    return;
  }
  self->quitting = TRUE;
  g_message("[APP] Shutting down desktop application");
  clear_tray(self);
  if (self->window != nullptr) {
    gtk_widget_destroy(GTK_WIDGET(self->window));
  }
  g_application_quit(G_APPLICATION(self));
}

static void quit_requested_cb(GObject* object,
                              GAsyncResult* result,
                              gpointer user_data) {
  g_autoptr(MyApplication) self = MY_APPLICATION(user_data);
  g_autoptr(GError) error = nullptr;
  g_autoptr(FlMethodResponse) response =
      fl_method_channel_invoke_method_finish(FL_METHOD_CHANNEL(object), result,
                                           &error);
  if (self->quitting) {
    return;
  }
  FlValue* handled =
      response != nullptr ? fl_method_response_get_result(response, &error)
                          : nullptr;
  if (handled == nullptr || fl_value_get_type(handled) != FL_VALUE_TYPE_BOOL ||
      !fl_value_get_bool(handled)) {
    // A close before Dart has initialized must still be able to exit.
    quit_application(self);
  }
}

static void request_quit(MyApplication* self) {
  if (self->quitting || self->quit_requested) {
    return;
  }
  self->quit_requested = TRUE;
  if (self->desktop_channel == nullptr) {
    quit_application(self);
    return;
  }
  // Dart flushes settings and disposes speech before calling the final quit.
  fl_method_channel_invoke_method(
      self->desktop_channel, "quitRequested", nullptr, self->quit_cancellable,
      quit_requested_cb, g_object_ref(self));
}

static gboolean window_delete_cb(GtkWidget* window,
                                 GdkEvent* event,
                                 MyApplication* self) {
  g_message("[UI] Desktop close background=%s daemon=%s",
            self->background_enabled ? "true" : "false",
            self->daemon_mode ? "true" : "false");
  if ((self->background_enabled || self->daemon_mode) &&
      !self->ui_only_mode && !self->quitting) {
    gtk_widget_hide(window);
  } else {
    request_quit(self);
  }
  return TRUE;
}

static gboolean is_value_type(FlValue* value, FlValueType type) {
  return value != nullptr && fl_value_get_type(value) == type;
}

static FlMethodResponse* invalid_arguments(const gchar* message) {
  return FL_METHOD_RESPONSE(
      fl_method_error_response_new("invalid-arguments", message, nullptr));
}

static gboolean display_is_x11() {
  GdkDisplay* display = gdk_display_get_default();
  if (display == nullptr) return FALSE;
#ifdef GDK_WINDOWING_X11
  return GDK_IS_X11_DISPLAY(display);
#else
  return FALSE;
#endif
}

static gboolean compact_move_cb(gpointer user_data) {
  MyApplication* self = MY_APPLICATION(user_data);
  self->compact_move_source = 0;
  if (self->compact_mode && self->window != nullptr && display_is_x11()) {
    gtk_window_move(self->window, self->compact_target_x,
                    self->compact_target_y);
  }
  return G_SOURCE_REMOVE;
}

// Maximizing immediately in the same batch as the normal-geometry restore can
// lose to the pending resize/move requests. Apply the saved maximized or
// fullscreen state once the restored geometry has landed.
static gboolean restore_window_state_cb(gpointer user_data) {
  MyApplication* self = MY_APPLICATION(user_data);
  self->restore_state_source = 0;
  if (self->window == nullptr || self->compact_mode || self->quitting) {
    return G_SOURCE_REMOVE;
  }
  if (self->compact_saved_maximized) gtk_window_maximize(self->window);
  if (self->compact_saved_fullscreen) gtk_window_fullscreen(self->window);
  return G_SOURCE_REMOVE;
}

static gboolean resume_normal_tracking_cb(gpointer user_data) {
  MyApplication* self = MY_APPLICATION(user_data);
  self->resume_tracking_source = 0;
  self->suppress_normal_tracking = FALSE;
  if (self->window != nullptr && !self->compact_mode && !self->quitting) {
    // Pin the restored normal bounds; transition configure events are done.
    self->normal_x = self->compact_saved_x;
    self->normal_y = self->compact_saved_y;
    self->normal_width = self->compact_saved_width;
    self->normal_height = self->compact_saved_height;
    self->normal_geometry_valid = TRUE;
  }
  return G_SOURCE_REMOVE;
}

static gboolean enter_ultra_small_mode(MyApplication* self) {
  if (self->window == nullptr || self->quitting) return FALSE;
  if (self->compact_mode) return TRUE;
  if (self->restore_state_source != 0) {
    g_source_remove(self->restore_state_source);
    self->restore_state_source = 0;
  }
  if (self->resume_tracking_source != 0) {
    g_source_remove(self->resume_tracking_source);
    self->resume_tracking_source = 0;
  }
  self->suppress_normal_tracking = TRUE;
  GtkWindow* window = self->window;
  GdkWindow* gdk_window = gtk_widget_get_window(GTK_WIDGET(window));
  GdkWindowState state =
      gdk_window != nullptr ? gdk_window_get_state(gdk_window)
                            : static_cast<GdkWindowState>(0);
  const gboolean fullscreen = (state & GDK_WINDOW_STATE_FULLSCREEN) != 0;
  const gboolean maximized = (state & GDK_WINDOW_STATE_MAXIMIZED) != 0;

  self->compact_saved_fullscreen = fullscreen;
  self->compact_saved_maximized = maximized;
  self->compact_saved_decorated = gtk_window_get_decorated(window);

  // Current bounds are used only to center the tiny patch (for example in the
  // middle of a maximized/fullscreen window).
  gint current_x = 0;
  gint current_y = 0;
  gint current_width = 0;
  gint current_height = 0;
  gtk_window_get_position(window, &current_x, &current_y);
  gtk_window_get_size(window, &current_width, &current_height);
  if (current_width <= 0 || current_height <= 0) {
    current_width = 400;
    current_height = 711;
  }

  if (!fullscreen && !maximized && current_width >= 1 &&
      current_height >= 1) {
    self->compact_saved_x = current_x;
    self->compact_saved_y = current_y;
    self->compact_saved_width = current_width;
    self->compact_saved_height = current_height;
    self->normal_x = current_x;
    self->normal_y = current_y;
    self->normal_width = current_width;
    self->normal_height = current_height;
    self->normal_geometry_valid = TRUE;
  } else if (self->normal_geometry_valid && self->normal_width > 0 &&
             self->normal_height > 0) {
    self->compact_saved_x = self->normal_x;
    self->compact_saved_y = self->normal_y;
    self->compact_saved_width = self->normal_width;
    self->compact_saved_height = self->normal_height;
  } else {
    self->compact_saved_x = current_x;
    self->compact_saved_y = current_y;
    self->compact_saved_width = 400;
    self->compact_saved_height = 711;
  }

  if (fullscreen) gtk_window_unfullscreen(window);
  if (maximized) gtk_window_unmaximize(window);

  // The normal 400x711 lower bound is suspended only while compact. GTK
  // resets a window to its default size when toggling resizable, so fixed
  // min=max hints are used instead of set_resizable(FALSE).
  GdkGeometry relaxed_hints = {};
  relaxed_hints.min_width = 1;
  relaxed_hints.min_height = 1;
  gtk_window_set_geometry_hints(window, nullptr, &relaxed_hints,
                                GDK_HINT_MIN_SIZE);
  if (self->header_bar != nullptr) {
    gtk_widget_hide(self->header_bar);
  }
  gtk_window_set_decorated(window, FALSE);
  gtk_window_set_keep_above(window, TRUE);
  gtk_window_resize(window, 168, 56);
  GdkGeometry compact_hints = {};
  compact_hints.min_width = 168;
  compact_hints.min_height = 56;
  compact_hints.max_width = 168;
  compact_hints.max_height = 56;
  gtk_window_set_geometry_hints(
      window, nullptr, &compact_hints,
      static_cast<GdkWindowHints>(GDK_HINT_MIN_SIZE | GDK_HINT_MAX_SIZE));

  if (display_is_x11()) {
    const gint compact_w = 168;
    const gint compact_h = 56;
    gint x = current_x + (current_width - compact_w) / 2;
    gint y = current_y + (current_height - compact_h) / 2;
    GdkDisplay* display = gdk_display_get_default();
    GdkMonitor* monitor = gdk_display_get_monitor_at_point(
        display, current_x + current_width / 2,
        current_y + current_height / 2);
    if (monitor == nullptr && gdk_display_get_n_monitors(display) > 0) {
      monitor = gdk_display_get_monitor(display, 0);
    }
    if (monitor != nullptr) {
      GdkRectangle area = {};
      gdk_monitor_get_workarea(monitor, &area);
      x = CLAMP(x, area.x, MAX(area.x, area.x + area.width - compact_w));
      y = CLAMP(y, area.y, MAX(area.y, area.y + area.height - compact_h));
    }
    // Moving before KWin has applied the shrink gets clamped against the old
    // 400x711 geometry. Apply an immediate best-effort move and a short
    // deferred correction once the compact geometry has landed.
    self->compact_target_x = x;
    self->compact_target_y = y;
    gtk_window_move(window, x, y);
    if (self->compact_move_source != 0) {
      g_source_remove(self->compact_move_source);
    }
    self->compact_move_source = g_timeout_add_full(
        G_PRIORITY_DEFAULT, 80, compact_move_cb, g_object_ref(self),
        g_object_unref);
  }

  self->compact_mode = TRUE;
  g_message("[STATE] Ultra-small=%s", "true");
  return TRUE;
}

static gboolean exit_ultra_small_mode(MyApplication* self) {
  if (self->window == nullptr) return FALSE;
  if (!self->compact_mode) return TRUE;
  GtkWindow* window = self->window;
  self->compact_mode = FALSE;
  if (self->compact_move_source != 0) {
    g_source_remove(self->compact_move_source);
    self->compact_move_source = 0;
  }

  gtk_window_set_keep_above(window, self->always_on_top);
  if (self->header_bar != nullptr) {
    gtk_widget_show(self->header_bar);
  }
  gtk_window_set_decorated(window, self->compact_saved_decorated);
  apply_minimum_window_size(window);
  gtk_window_resize(window, self->compact_saved_width,
                    self->compact_saved_height);
  if (display_is_x11()) {
    gtk_window_move(window, self->compact_saved_x, self->compact_saved_y);
  }
  if (self->compact_saved_maximized || self->compact_saved_fullscreen) {
    if (self->restore_state_source != 0) {
      g_source_remove(self->restore_state_source);
    }
    self->restore_state_source = g_timeout_add_full(
        G_PRIORITY_DEFAULT, 100, restore_window_state_cb, g_object_ref(self),
        g_object_unref);
  }
  if (self->resume_tracking_source != 0) {
    g_source_remove(self->resume_tracking_source);
  }
  self->resume_tracking_source = g_timeout_add_full(
      G_PRIORITY_DEFAULT, 250, resume_normal_tracking_cb, g_object_ref(self),
      g_object_unref);
  g_message("[STATE] Ultra-small=%s", "false");
  return TRUE;
}

static void desktop_method_call_cb(FlMethodChannel* channel,
                                   FlMethodCall* method_call,
                                   gpointer user_data) {
  MyApplication* self = MY_APPLICATION(user_data);
  const gchar* method = fl_method_call_get_name(method_call);
  FlValue* args = fl_method_call_get_args(method_call);
  g_autoptr(FlMethodResponse) response = nullptr;
  gboolean quit_after_response = FALSE;

  if (g_strcmp0(method, "configure") == 0) {
    FlValue* background = is_value_type(args, FL_VALUE_TYPE_MAP)
                              ? fl_value_lookup_string(args, "background")
                              : nullptr;
    FlValue* top = is_value_type(args, FL_VALUE_TYPE_MAP)
                       ? fl_value_lookup_string(args, "alwaysOnTop")
                       : nullptr;
    if (!is_value_type(background, FL_VALUE_TYPE_BOOL) ||
        !is_value_type(top, FL_VALUE_TYPE_BOOL) ||
        fl_value_get_length(args) != 2) {
      response = invalid_arguments(
          "configure requires background and alwaysOnTop booleans.");
    } else {
      self->background_enabled = fl_value_get_bool(background);
      self->always_on_top = fl_value_get_bool(top);
      g_message("[STATE] Desktop background=%s alwaysOnTop=%s",
                self->background_enabled ? "true" : "false",
                self->always_on_top ? "true" : "false");
      // This is a window-manager hint, not a guarantee on Wayland.
      if (!self->compact_mode) {
        gtk_window_set_keep_above(self->window, self->always_on_top);
      }
      if (!self->background_enabled && !self->daemon_mode &&
          !gtk_widget_get_visible(GTK_WIDGET(self->window))) {
        show_window(self);
      }
      update_tray_visibility(self);
      g_autoptr(FlValue) hidden = fl_value_new_bool(window_hidden(self));
      response = FL_METHOD_RESPONSE(fl_method_success_response_new(hidden));
    }
  } else if (g_strcmp0(method, "fullscreen") == 0) {
    if (!is_value_type(args, FL_VALUE_TYPE_BOOL)) {
      response = invalid_arguments("fullscreen requires a boolean.");
    } else {
      if (!self->compact_mode) {
        if (fl_value_get_bool(args)) {
          gtk_window_fullscreen(self->window);
        } else {
          gtk_window_unfullscreen(self->window);
        }
      }
      response = FL_METHOD_RESPONSE(fl_method_success_response_new(nullptr));
    }
  } else if (g_strcmp0(method, "ultraSmallMode") == 0) {
    if (!is_value_type(args, FL_VALUE_TYPE_BOOL)) {
      response = invalid_arguments("ultraSmallMode requires a boolean.");
    } else {
      gboolean enabled = fl_value_get_bool(args);
      gboolean applied = enabled ? enter_ultra_small_mode(self)
                                 : exit_ultra_small_mode(self);
      g_autoptr(FlValue) result = fl_value_new_bool(applied);
      response = FL_METHOD_RESPONSE(fl_method_success_response_new(result));
    }
  } else if (g_strcmp0(method, "notify") == 0) {
    FlValue* title = is_value_type(args, FL_VALUE_TYPE_MAP)
                         ? fl_value_lookup_string(args, "title")
                         : nullptr;
    FlValue* body = is_value_type(args, FL_VALUE_TYPE_MAP)
                        ? fl_value_lookup_string(args, "body")
                        : nullptr;
    if (!is_value_type(title, FL_VALUE_TYPE_STRING) ||
        !is_value_type(body, FL_VALUE_TYPE_STRING) ||
        fl_value_get_length(args) != 2) {
      response =
          invalid_arguments("notify requires title and body strings.");
    } else {
      g_autoptr(GNotification) notification =
          g_notification_new(fl_value_get_string(title));
      g_notification_set_body(notification, fl_value_get_string(body));
      g_notification_set_default_action(notification, "app.open");
      g_notification_add_button(notification, "Open", "app.open");
      g_application_send_notification(G_APPLICATION(self), "solasflow-status",
                                       notification);
      g_message("[UI] Desktop notification queued");
      response = FL_METHOD_RESPONSE(fl_method_success_response_new(nullptr));
    }
  } else if (g_strcmp0(method, "beginMove") == 0) {
    if (self->window != nullptr && self->compact_mode) {
      GdkDisplay* display = gdk_display_get_default();
      GdkSeat* seat = display != nullptr
                          ? gdk_display_get_default_seat(display)
                          : nullptr;
      GdkDevice* pointer =
          seat != nullptr ? gdk_seat_get_pointer(seat) : nullptr;
      gint x = 0;
      gint y = 0;
      if (pointer != nullptr) {
        gdk_device_get_position(pointer, nullptr, &x, &y);
      }
      gtk_window_begin_move_drag(self->window, 1, x, y, GDK_CURRENT_TIME);
    }
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(nullptr));
  } else if (g_strcmp0(method, "hide") == 0 ||
             g_strcmp0(method, "show") == 0 ||
             g_strcmp0(method, "quit") == 0) {
    if (args != nullptr && fl_value_get_type(args) != FL_VALUE_TYPE_NULL) {
      response = invalid_arguments("hide, show and quit take no arguments.");
    } else {
      if (g_strcmp0(method, "hide") == 0) {
        gtk_widget_hide(GTK_WIDGET(self->window));
      } else if (g_strcmp0(method, "show") == 0) {
        show_window(self);
      } else {
        if (self->compact_mode) exit_ultra_small_mode(self);
        quit_after_response = TRUE;
      }
      response = FL_METHOD_RESPONSE(fl_method_success_response_new(nullptr));
    }
  } else {
    response = FL_METHOD_RESPONSE(fl_method_not_implemented_response_new());
  }

  g_autoptr(GError) error = nullptr;
  if (!fl_method_call_respond(method_call, response, &error)) {
    g_warning("Failed to respond on desktop channel: %s", error->message);
  }
  if (quit_after_response) {
    quit_application(self);
  }
}

static void open_action_cb(GSimpleAction* action,
                           GVariant* parameter,
                           MyApplication* self) {
  g_application_activate(G_APPLICATION(self));
}

static gboolean restore_daemon_window_idle(gpointer user_data) {
  MyApplication* self = MY_APPLICATION(user_data);
  if (self->quitting || self->window == nullptr ||
      !self->hide_after_first_frame) {
    return G_SOURCE_REMOVE;
  }
  self->hide_after_first_frame = FALSE;
  self->start_hidden = FALSE;
  self->window_needs_size = TRUE;
  gtk_widget_hide(GTK_WIDGET(self->window));
  gtk_widget_set_opacity(GTK_WIDGET(self->window), 1.0);
  gtk_window_set_skip_taskbar_hint(self->window, FALSE);
  gtk_window_set_skip_pager_hint(self->window, FALSE);
  g_message("[STATE] Daemon window hidden to tray");
  return G_SOURCE_REMOVE;
}

// Called when first Flutter frame received.
static void first_frame_cb(MyApplication* self, FlView* view) {
  g_message("[APP] First desktop frame rendered");
  if (self->hide_after_first_frame) {
    g_idle_add_full(G_PRIORITY_DEFAULT_IDLE, restore_daemon_window_idle,
                    g_object_ref(self), (GDestroyNotify)g_object_unref);
  }
}

// Implements GApplication::activate.
static void my_application_activate(GApplication* application) {
  MyApplication* self = MY_APPLICATION(application);
  if (self->window != nullptr) {
    if (self->daemon_mode) {
      launch_ui_process(self);
    } else {
      show_window(self);
    }
    return;
  }
  if (self->quitting) {
    return;
  }
  GtkWindow* window =
      GTK_WINDOW(gtk_application_window_new(GTK_APPLICATION(application)));
  self->window = window;
  self->is_daemon_process =
      g_strcmp0(g_getenv("SOLASFLOW_DAEMON"), "1") == 0;
  if (self->start_hidden) {
    self->daemon_mode = TRUE;
    self->hide_after_first_frame = TRUE;
  }
  if (!self->is_daemon_process && !self->daemon_mode &&
      daemon_service_running()) {
    self->ui_only_mode = TRUE;
    g_message("[STATE] Daemon owns tray/execution; UI process only");
  }
  g_signal_connect(window, "delete-event", G_CALLBACK(window_delete_cb), self);
  g_signal_connect(window, "destroy", G_CALLBACK(window_destroy_cb), self);
  g_signal_connect(window, "show", G_CALLBACK(visibility_changed_cb), self);
  g_signal_connect(window, "hide", G_CALLBACK(visibility_changed_cb), self);
  g_signal_connect(window, "window-state-event", G_CALLBACK(window_state_cb),
                   self);
  g_signal_connect(window, "configure-event", G_CALLBACK(window_configure_cb),
                   self);
  create_tray(self);

  // Use a header bar when running in GNOME as this is the common style used
  // by applications and is the setup most users will be using (e.g. Ubuntu
  // desktop).
  // If running on X and not using GNOME then just use a traditional title bar
  // in case the window manager does more exotic layout, e.g. tiling.
  // If running on Wayland assume the header bar will work (may need changing
  // if future cases occur).
  gboolean use_header_bar = TRUE;
#ifdef GDK_WINDOWING_X11
  GdkScreen* screen = gtk_window_get_screen(window);
  if (GDK_IS_X11_SCREEN(screen)) {
    const gchar* wm_name = gdk_x11_screen_get_window_manager_name(screen);
    if (g_strcmp0(wm_name, "GNOME Shell") != 0) {
      use_header_bar = FALSE;
    }
  }
#endif
  if (use_header_bar) {
    GtkHeaderBar* header_bar = GTK_HEADER_BAR(gtk_header_bar_new());
    gtk_widget_show(GTK_WIDGET(header_bar));
    gtk_header_bar_set_title(header_bar, "Solas Flow");
    gtk_header_bar_set_show_close_button(header_bar, TRUE);
    gtk_window_set_titlebar(window, GTK_WIDGET(header_bar));
    self->header_bar = GTK_WIDGET(header_bar);
  } else {
    self->header_bar = nullptr;
    gtk_window_set_title(window, "Solas Flow");
  }
  gtk_window_set_icon_name(window, "solasflow");

  if (self->start_hidden) {
    // Map one transparent tiny frame so Flutter starts and runs Dart/timers,
    // then hide the window right after the first frame instead of showing UI.
    gtk_window_set_default_size(window, 1, 1);
    gtk_window_set_skip_taskbar_hint(window, TRUE);
    gtk_window_set_skip_pager_hint(window, TRUE);
    gtk_widget_set_opacity(GTK_WIDGET(window), 0.0);
  } else {
    // Starts at 400x711 and enforces only that lower bound; growth, resize
    // and placement are unrestricted.
    gtk_window_set_default_size(window, 400, 711);
    apply_minimum_window_size(window);
  }

  g_autoptr(FlDartProject) project = fl_dart_project_new();
  fl_dart_project_set_dart_entrypoint_arguments(
      project, self->dart_entrypoint_arguments);

  FlView* view = fl_view_new(project);
  GdkRGBA background_color;
  // Background defaults to black, override it here if necessary, e.g. #00000000
  // for transparent.
  gdk_rgba_parse(&background_color, "#000000");
  fl_view_set_background_color(view, &background_color);
  gtk_widget_show(GTK_WIDGET(view));
  gtk_container_add(GTK_CONTAINER(window), GTK_WIDGET(view));

  g_autoptr(FlStandardMethodCodec) codec = fl_standard_method_codec_new();
  self->desktop_channel = fl_method_channel_new(
      fl_engine_get_binary_messenger(fl_view_get_engine(view)),
      "com.atherpulse.solasflow/desktop", FL_METHOD_CODEC(codec));
  self->quit_cancellable = g_cancellable_new();
  fl_method_channel_set_method_call_handler(
      self->desktop_channel, desktop_method_call_cb, self, nullptr);

  // Map before rendering: a saved background preference must not leave a cold
  // launch waiting for its first frame in an unmapped window.
  g_signal_connect_swapped(view, "first-frame", G_CALLBACK(first_frame_cb),
                           self);
  gtk_widget_show(GTK_WIDGET(window));
  gtk_widget_realize(GTK_WIDGET(view));

  fl_register_plugins(FL_PLUGIN_REGISTRY(view));

  gtk_widget_grab_focus(GTK_WIDGET(view));
}

// Implements GApplication::local_command_line.
static gboolean my_application_local_command_line(GApplication* application,
                                                  gchar*** arguments,
                                                  int* exit_status) {
  MyApplication* self = MY_APPLICATION(application);
  gboolean daemon_requested = FALSE;
  // Strip out the first argument as it is the binary name and keep app flags
  // out of the Flutter entrypoint arguments.
  g_clear_pointer(&self->dart_entrypoint_arguments, g_strfreev);
  GPtrArray* dart_args = g_ptr_array_new();
  for (gint i = 1; (*arguments)[i] != nullptr; ++i) {
    const gchar* argument = (*arguments)[i];
    if (g_strcmp0(argument, "--daemon") == 0) {
      daemon_requested = TRUE;
      continue;
    }
    g_ptr_array_add(dart_args, g_strdup(argument));
  }
  g_ptr_array_add(dart_args, nullptr);
  self->dart_entrypoint_arguments =
      reinterpret_cast<gchar**>(g_ptr_array_free(dart_args, FALSE));
  if (daemon_requested) {
    self->daemon_mode = TRUE;
    self->start_hidden = TRUE;
  }

  g_autoptr(GError) error = nullptr;
  if (!g_application_register(application, nullptr, &error)) {
    g_warning("Failed to register: %s", error->message);
    *exit_status = 1;
    return TRUE;
  }

  g_application_activate(application);
  *exit_status = 0;

  return TRUE;
}

// Implements GApplication::startup.
static void my_application_startup(GApplication* application) {
  G_APPLICATION_CLASS(my_application_parent_class)->startup(application);
  g_autoptr(GSimpleAction) open_action = g_simple_action_new("open", nullptr);
  g_signal_connect(open_action, "activate", G_CALLBACK(open_action_cb),
                   application);
  g_action_map_add_action(G_ACTION_MAP(application), G_ACTION(open_action));
}

// Implements GApplication::shutdown.
static void my_application_shutdown(GApplication* application) {
  MyApplication* self = MY_APPLICATION(application);
  self->quitting = TRUE;
  clear_desktop_channel(self);
  clear_tray(self);
  g_application_withdraw_notification(application, "solasflow-status");
  G_APPLICATION_CLASS(my_application_parent_class)->shutdown(application);
}

// Implements GObject::dispose.
static void my_application_dispose(GObject* object) {
  MyApplication* self = MY_APPLICATION(object);
  clear_desktop_channel(self);
  clear_tray(self);
  g_clear_pointer(&self->dart_entrypoint_arguments, g_strfreev);
  G_OBJECT_CLASS(my_application_parent_class)->dispose(object);
}

static void my_application_class_init(MyApplicationClass* klass) {
  G_APPLICATION_CLASS(klass)->activate = my_application_activate;
  G_APPLICATION_CLASS(klass)->local_command_line =
      my_application_local_command_line;
  G_APPLICATION_CLASS(klass)->startup = my_application_startup;
  G_APPLICATION_CLASS(klass)->shutdown = my_application_shutdown;
  G_OBJECT_CLASS(klass)->dispose = my_application_dispose;
}

static void my_application_init(MyApplication* self) {}

MyApplication* my_application_new() {
  const gboolean daemon =
      g_strcmp0(g_getenv("SOLASFLOW_DAEMON"), "1") == 0;
  // The daemon shares the desktop application ID (so shared_preferences,
  // icons and pending clock deadlines resolve to the exact same files) but is
  // NON_UNIQUE, allowing a separate normal UI process to coexist.
  g_set_prgname(APPLICATION_ID);
  const GApplicationFlags flags =
      daemon ? G_APPLICATION_NON_UNIQUE : static_cast<GApplicationFlags>(0);

  return MY_APPLICATION(g_object_new(my_application_get_type(),
                                     "application-id", APPLICATION_ID,
                                     "flags", flags, nullptr));
}