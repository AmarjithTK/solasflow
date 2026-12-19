#include "flutter_window.h"

#include <algorithm>
#include <optional>

#include <flutter/standard_method_codec.h>
#include <flutter_windows.h>

#include "flutter/generated_plugin_registrant.h"

FlutterWindow::FlutterWindow(const flutter::DartProject& project)
    : project_(project) {}

FlutterWindow::~FlutterWindow() {}

bool FlutterWindow::OnCreate() {
  if (!Win32Window::OnCreate()) {
    return false;
  }

  RECT frame = GetClientArea();

  // The size here must match the window dimensions to avoid unnecessary surface
  // creation / destruction in the startup path.
  flutter_controller_ = std::make_unique<flutter::FlutterViewController>(
      frame.right - frame.left, frame.bottom - frame.top, project_);
  // Ensure that basic setup of the controller was successful.
  if (!flutter_controller_->engine() || !flutter_controller_->view()) {
    return false;
  }
  RegisterPlugins(flutter_controller_->engine());
  SetChildContent(flutter_controller_->view()->GetNativeWindow());

  desktop_channel_ =
      std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
          flutter_controller_->engine()->messenger(),
          "com.atherpulse.solasflow/desktop",
          &flutter::StandardMethodCodec::GetInstance());
  desktop_channel_->SetMethodCallHandler(
      [this](const flutter::MethodCall<flutter::EncodableValue>& call,
             std::unique_ptr<
                 flutter::MethodResult<flutter::EncodableValue>> result) {
        const std::string& method = call.method_name();
        HWND hwnd = GetHandle();
        if (method == "configure") {
          bool top = false;
          if (const auto* args =
                  std::get_if<flutter::EncodableMap>(call.arguments())) {
            auto it = args->find(flutter::EncodableValue(std::string("alwaysOnTop")));
            if (it != args->end()) {
              if (const auto* value =
                      std::get_if<bool>(&it->second)) {
                top = *value;
              }
            }
          }
          always_on_top_ = top;
          if (hwnd != nullptr && !compact_mode_) {
            SetWindowPos(hwnd, top ? HWND_TOPMOST : HWND_NOTOPMOST, 0, 0, 0, 0,
                         SWP_NOMOVE | SWP_NOSIZE | SWP_NOACTIVATE);
          }
          bool hidden = hwnd == nullptr || !::IsWindowVisible(hwnd);
          result->Success(flutter::EncodableValue(hidden));
        } else if (method == "fullscreen") {
          result->Success();
        } else if (method == "ultraSmallMode") {
          bool enable = false;
          if (const auto* value =
                  std::get_if<bool>(call.arguments())) {
            enable = *value;
          }
          bool applied =
              enable ? EnterUltraSmallMode() : ExitUltraSmallMode();
          result->Success(flutter::EncodableValue(applied));
        } else if (method == "beginMove") {
          if (hwnd != nullptr && compact_mode_) {
            ::ReleaseCapture();
            ::SendMessageW(hwnd, WM_NCLBUTTONDOWN, HTCAPTION, 0);
          }
          result->Success();
        } else if (method == "hide") {
          if (hwnd != nullptr) ::ShowWindow(hwnd, SW_HIDE);
          result->Success();
        } else if (method == "show") {
          if (hwnd != nullptr) {
            ::ShowWindow(hwnd, compact_mode_ ? SW_SHOWNOACTIVATE
                                             : SW_SHOWNORMAL);
          }
          result->Success();
        } else if (method == "quit") {
          if (hwnd != nullptr) ::PostMessageW(hwnd, WM_CLOSE, 0, 0);
          result->Success();
        } else if (method == "notify") {
          result->Success();
        } else {
          result->NotImplemented();
        }
      });

  flutter_controller_->engine()->SetNextFrameCallback([&]() {
    this->Show();
  });

  // Flutter can complete the first frame before the "show window" callback is
  // registered. The following call ensures a frame is pending to ensure the
  // window is shown. It is a no-op if the first frame hasn't completed yet.
  flutter_controller_->ForceRedraw();

  return true;
}

void FlutterWindow::OnDestroy() {
  desktop_channel_.reset();
  if (flutter_controller_) {
    flutter_controller_ = nullptr;
  }

  Win32Window::OnDestroy();
}

bool FlutterWindow::EnterUltraSmallMode() {
  HWND hwnd = GetHandle();
  if (hwnd == nullptr) return false;
  if (compact_mode_) return true;

  saved_style_ = ::GetWindowLongPtrW(hwnd, GWL_STYLE);
  saved_exstyle_ = ::GetWindowLongPtrW(hwnd, GWL_EXSTYLE);
  saved_placement_.length = sizeof(WINDOWPLACEMENT);
  ::GetWindowPlacement(hwnd, &saved_placement_);
  ::GetWindowRect(hwnd, &saved_rect_);

  LONG_PTR style = saved_style_;
  style &= ~(WS_CAPTION | WS_THICKFRAME | WS_SYSMENU | WS_MINIMIZEBOX |
             WS_MAXIMIZEBOX);
  style |= WS_POPUP;
  constexpr LONG_PTR kFrameExStyles =
      WS_EX_CLIENTEDGE | WS_EX_WINDOWEDGE | WS_EX_STATICEDGE |
      WS_EX_DLGMODALFRAME;
  ::SetWindowLongPtrW(hwnd, GWL_STYLE, style);
  ::SetWindowLongPtrW(hwnd, GWL_EXSTYLE, saved_exstyle_ & ~kFrameExStyles);

  HMONITOR monitor = ::MonitorFromRect(&saved_rect_, MONITOR_DEFAULTTONEAREST);
  UINT dpi = monitor != nullptr ? FlutterDesktopGetDpiForMonitor(monitor) : 0;
  if (dpi == 0) dpi = 96;
  const int width = ::MulDiv(168, static_cast<int>(dpi), 96);
  const int height = ::MulDiv(56, static_cast<int>(dpi), 96);
  int x = saved_rect_.left +
          ((saved_rect_.right - saved_rect_.left) - width) / 2;
  int y = saved_rect_.top +
          ((saved_rect_.bottom - saved_rect_.top) - height) / 2;
  MONITORINFO info{};
  info.cbSize = sizeof(MONITORINFO);
  if (monitor != nullptr && ::GetMonitorInfoW(monitor, &info)) {
    const RECT& work = info.rcWork;
    x = std::clamp(x, static_cast<int>(work.left),
                   std::max(static_cast<int>(work.left),
                            static_cast<int>(work.right) - width));
    y = std::clamp(y, static_cast<int>(work.top),
                   std::max(static_cast<int>(work.top),
                            static_cast<int>(work.bottom) - height));
  }

  ::SetWindowPos(hwnd, HWND_TOPMOST, x, y, width, height,
                 SWP_FRAMECHANGED | SWP_SHOWWINDOW);
  compact_mode_ = true;
  return true;
}

bool FlutterWindow::ExitUltraSmallMode() {
  HWND hwnd = GetHandle();
  if (hwnd == nullptr) return false;
  if (!compact_mode_) return true;

  compact_mode_ = false;
  ::SetWindowLongPtrW(hwnd, GWL_STYLE, saved_style_);
  ::SetWindowLongPtrW(hwnd, GWL_EXSTYLE, saved_exstyle_);
  saved_placement_.length = sizeof(WINDOWPLACEMENT);
  ::SetWindowPlacement(hwnd, &saved_placement_);
  ::SetWindowPos(hwnd, always_on_top_ ? HWND_TOPMOST : HWND_NOTOPMOST, 0, 0, 0,
                 0, SWP_NOMOVE | SWP_NOSIZE | SWP_NOACTIVATE | SWP_FRAMECHANGED);
  ::ShowWindow(hwnd, saved_placement_.showCmd == SW_SHOWMAXIMIZED
                         ? SW_SHOWMAXIMIZED
                         : SW_SHOWNORMAL);
  ::SetForegroundWindow(hwnd);
  return true;
}

LRESULT
FlutterWindow::MessageHandler(HWND hwnd, UINT const message,
                              WPARAM const wparam,
                              LPARAM const lparam) noexcept {
  // Give Flutter, including plugins, an opportunity to handle window messages.
  if (flutter_controller_) {
    std::optional<LRESULT> result =
        flutter_controller_->HandleTopLevelWindowProc(hwnd, message, wparam,
                                                      lparam);
    if (result) {
      return *result;
    }
  }

  switch (message) {
    case WM_FONTCHANGE:
      flutter_controller_->engine()->ReloadSystemFonts();
      break;
  }

  return Win32Window::MessageHandler(hwnd, message, wparam, lparam);
}
