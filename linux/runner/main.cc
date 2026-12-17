#include "my_application.h"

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
  }
  g_autoptr(MyApplication) app = my_application_new();
  return g_application_run(G_APPLICATION(app), argc, argv);
}
