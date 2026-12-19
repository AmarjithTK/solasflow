#include "my_application.h"

#include <stdlib.h>
#include <unistd.h>

int main(int argc, char** argv) {
  gboolean daemon = FALSE;
  for (int i = 1; i < argc; ++i) {
    if (g_strcmp0(argv[i], "--daemon") == 0) {
      daemon = TRUE;
    }
  }
  if (daemon) {
    // Give the background executor its own GApplication identity so a normal
    // UI launch is a separate process rather than activating the daemon.
    g_setenv("SOLASFLOW_DAEMON", "1", TRUE);
  } else {
    // Wayland's xdg-shell has no always-on-top request. Run the interactive UI
    // through XWayland when available so ultra-small always-on-top and exact
    // window restore work reliably; pure-Wayland sessions without XWayland (or
    // an explicitly chosen GDK backend) keep the native best-effort path.
    const gchar* wayland = g_getenv("WAYLAND_DISPLAY");
    const gchar* display = g_getenv("DISPLAY");
    const gchar* backend = g_getenv("GDK_BACKEND");
    const gchar* retried = g_getenv("SOLASFLOW_XWAYLAND_RETRY");
    const gboolean has_xwayland =
        wayland != nullptr && wayland[0] != '\0' && display != nullptr &&
        display[0] != '\0';
    const gboolean explicit_backend =
        backend != nullptr && backend[0] != '\0';
    if (has_xwayland && !explicit_backend &&
        (retried == nullptr || retried[0] == '\0')) {
      // Keep Wayland as a fallback if the XWayland display cannot be opened.
      g_setenv("GDK_BACKEND", "x11,wayland", TRUE);
      g_setenv("SOLASFLOW_XWAYLAND_RETRY", "1", TRUE);
      execv("/proc/self/exe", argv);
      g_unsetenv("SOLASFLOW_XWAYLAND_RETRY");
    }
  }
  g_autoptr(MyApplication) app = my_application_new();
  return g_application_run(G_APPLICATION(app), argc, argv);
}
