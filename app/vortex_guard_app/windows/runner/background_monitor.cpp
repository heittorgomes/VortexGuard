#include <windows.h>
#include <shellapi.h>
#include <winhttp.h>

#include <string>

#include "resource.h"

#pragma comment(lib, "winhttp.lib")
#pragma comment(lib, "shell32.lib")

namespace {
constexpr UINT kTimerId = 1;
constexpr UINT kStopTimerId = 2;
constexpr UINT kAnimationTimerId = 3;
constexpr UINT kTrayMessage = WM_APP + 1;
constexpr UINT kOpenCommand = 1001;
constexpr UINT kExitCommand = 1002;
constexpr UINT kExitApplicationMessage = WM_APP + 10;
constexpr UINT kOneShotTrayMessage = WM_APP + 20;
constexpr UINT kOneShotTimerId = 4;
constexpr wchar_t kMutexName[] = L"Local\\VortexGuard.BackgroundMonitor";
constexpr wchar_t kStopEventName[] = L"Local\\VortexGuard.BackgroundMonitor.Stop";
constexpr wchar_t kWindowClass[] = L"VortexGuardBackgroundMonitor";
std::wstring g_one_shot_action;

double FindNumber(const std::wstring& json, const wchar_t* key,
                  double fallback) {
  const std::wstring marker = L"\"" + std::wstring(key) + L"\"";
  const size_t key_position = json.find(marker);
  if (key_position == std::wstring::npos) return fallback;
  const size_t colon = json.find(L':', key_position + marker.size());
  if (colon == std::wstring::npos) return fallback;
  const wchar_t* start = json.c_str() + colon + 1;
  wchar_t* end = nullptr;
  const double value = wcstod(start, &end);
  return end == start ? fallback : value;
}

std::wstring Utf8ToWide(const std::string& value) {
  if (value.empty()) return {};
  const int size = MultiByteToWideChar(CP_UTF8, 0, value.data(),
                                       static_cast<int>(value.size()), nullptr,
                                       0);
  std::wstring result(size, L'\0');
  MultiByteToWideChar(CP_UTF8, 0, value.data(),
                      static_cast<int>(value.size()), &result[0], size);
  return result;
}

bool ShowOneShotNotification(const wchar_t* title, const wchar_t* body,
                             const wchar_t* action) {
  g_one_shot_action = action ? action : L"";
  const HINSTANCE instance = GetModuleHandleW(nullptr);
  WNDCLASSW window_class = {};
  window_class.lpfnWndProc = [](HWND window, UINT message, WPARAM wparam,
                                LPARAM lparam) -> LRESULT {
    if (message == WM_TIMER && wparam == kOneShotTimerId) {
      PostQuitMessage(0);
      return 0;
    }
    if (message == kOneShotTrayMessage &&
        lparam == NIN_BALLOONUSERCLICK) {
      wchar_t path[MAX_PATH] = {};
      const DWORD length =
          GetModuleFileNameW(nullptr, path, ARRAYSIZE(path));
      if (length > 0 && length < ARRAYSIZE(path)) {
        wchar_t* separator = wcsrchr(path, L'\\');
        if (separator) {
          wcscpy_s(separator + 1, ARRAYSIZE(path) - (separator + 1 - path),
                   L"vortex_guard_app.exe");
          const std::wstring arguments =
              L"--notification-action \"" + g_one_shot_action + L"\"";
          ShellExecuteW(nullptr, L"open", path, arguments.c_str(), nullptr,
                        SW_SHOWNORMAL);
        }
      }
      PostQuitMessage(0);
      return 0;
    }
    return DefWindowProcW(window, message, wparam, lparam);
  };
  window_class.hInstance = instance;
  window_class.lpszClassName = L"VortexGuardOneShotNotification";
  RegisterClassW(&window_class);
  HWND window = CreateWindowExW(
      0, window_class.lpszClassName, L"VortexGuard notification", 0, 0, 0, 0,
      0, HWND_MESSAGE, nullptr, instance, nullptr);
  if (!window) return false;

  NOTIFYICONDATAW icon = {};
  icon.cbSize = sizeof(icon);
  icon.hWnd = window;
  icon.uID = 2;
  icon.uFlags = NIF_ICON | NIF_TIP | NIF_MESSAGE;
  icon.uCallbackMessage = kOneShotTrayMessage;
  icon.hIcon = LoadIconW(instance, MAKEINTRESOURCEW(IDI_APP_ICON));
  if (!icon.hIcon) icon.hIcon = LoadIconW(nullptr, IDI_INFORMATION);
  wcscpy_s(icon.szTip, L"VortexGuard");
  if (!Shell_NotifyIconW(NIM_ADD, &icon)) {
    DestroyWindow(window);
    UnregisterClassW(window_class.lpszClassName, instance);
    return false;
  }

  icon.uFlags = NIF_INFO;
  icon.dwInfoFlags = NIIF_WARNING;
  wcsncpy_s(icon.szInfoTitle, title, _TRUNCATE);
  wcsncpy_s(icon.szInfo, body, _TRUNCATE);
  const bool shown = Shell_NotifyIconW(NIM_MODIFY, &icon) == TRUE;
  SetTimer(window, kOneShotTimerId, 5000, nullptr);
  MSG message = {};
  while (GetMessageW(&message, nullptr, 0, 0) > 0) {
    TranslateMessage(&message);
    DispatchMessageW(&message);
  }
  KillTimer(window, kOneShotTimerId);
  Shell_NotifyIconW(NIM_DELETE, &icon);
  DestroyWindow(window);
  UnregisterClassW(window_class.lpszClassName, instance);
  return shown;
}

bool FetchWeather(double latitude, double longitude, std::wstring* response) {
  const std::wstring path =
      L"/v1/forecast?latitude=" + std::to_wstring(latitude) +
      L"&longitude=" + std::to_wstring(longitude) +
      L"&current=wind_gusts_10m,precipitation,surface_pressure"
      L"&timezone=auto";
  HINTERNET session = WinHttpOpen(
      L"VortexGuardBackgroundMonitor/1.0",
      WINHTTP_ACCESS_TYPE_AUTOMATIC_PROXY, WINHTTP_NO_PROXY_NAME,
      WINHTTP_NO_PROXY_BYPASS, 0);
  if (!session) return false;
  HINTERNET connection =
      WinHttpConnect(session, L"api.open-meteo.com", INTERNET_DEFAULT_HTTPS_PORT,
                     0);
  HINTERNET request =
      connection ? WinHttpOpenRequest(connection, L"GET", path.c_str(), nullptr,
                                      WINHTTP_NO_REFERER,
                                      WINHTTP_DEFAULT_ACCEPT_TYPES,
                                      WINHTTP_FLAG_SECURE)
                 : nullptr;
  bool success = false;
  if (request && WinHttpSendRequest(request, WINHTTP_NO_ADDITIONAL_HEADERS, 0,
                                    WINHTTP_NO_REQUEST_DATA, 0, 0, 0) &&
      WinHttpReceiveResponse(request, nullptr)) {
    std::string body;
    DWORD available = 0;
    while (WinHttpQueryDataAvailable(request, &available) && available > 0) {
      std::string chunk(available, '\0');
      DWORD read = 0;
      if (!WinHttpReadData(request, &chunk[0], available, &read)) break;
      body.append(chunk.data(), read);
    }
    *response = Utf8ToWide(body);
    success = !response->empty();
  }
  if (request) WinHttpCloseHandle(request);
  if (connection) WinHttpCloseHandle(connection);
  WinHttpCloseHandle(session);
  return success;
}

class Monitor {
 public:
  Monitor(double latitude, double longitude)
      : latitude_(latitude), longitude_(longitude) {}

  bool Start() {
    mutex_ = CreateMutexW(nullptr, TRUE, kMutexName);
    if (!mutex_ || GetLastError() == ERROR_ALREADY_EXISTS) return false;
    WNDCLASSW window_class = {};
    window_class.lpfnWndProc = WindowProc;
    window_class.hInstance = GetModuleHandleW(nullptr);
    window_class.lpszClassName = kWindowClass;
    RegisterClassW(&window_class);
    window_ = CreateWindowExW(0, kWindowClass, L"VortexGuard monitor", 0, 0,
                              0, 0, 0, HWND_MESSAGE, nullptr,
                              window_class.hInstance, this);
    if (!window_) return false;
    stop_event_ = CreateEventW(nullptr, TRUE, FALSE, kStopEventName);
    if (!stop_event_) return false;
    tray_icon_ = {};
    tray_icon_.cbSize = sizeof(tray_icon_);
    tray_icon_.hWnd = window_;
    tray_icon_.uID = 1;
    tray_icon_.uFlags = NIF_ICON | NIF_MESSAGE | NIF_TIP;
    tray_icon_.uCallbackMessage = kTrayMessage;
    tray_icon_.hIcon =
        LoadIconW(GetModuleHandleW(nullptr), MAKEINTRESOURCEW(IDI_APP_ICON));
    if (!tray_icon_.hIcon) {
      tray_icon_.hIcon = LoadIconW(nullptr, IDI_INFORMATION);
    }
    wcscpy_s(tray_icon_.szTip, L"VortexGuard - monitor em segundo plano");
    Shell_NotifyIconW(NIM_ADD, &tray_icon_);
    SetTimer(window_, kTimerId, 300000, nullptr);
    SetTimer(window_, kStopTimerId, 1000, nullptr);
    SetTimer(window_, kAnimationTimerId, 500, nullptr);
    CheckWeather();
    return true;
  }

  int Run() {
    MSG message = {};
    while (GetMessageW(&message, nullptr, 0, 0) > 0) {
      TranslateMessage(&message);
      DispatchMessageW(&message);
    }
    Shell_NotifyIconW(NIM_DELETE, &tray_icon_);
    if (stop_event_) {
      CloseHandle(stop_event_);
      stop_event_ = nullptr;
    }
    if (mutex_) {
      ReleaseMutex(mutex_);
      CloseHandle(mutex_);
      mutex_ = nullptr;
    }
    return 0;
  }

 private:
  static LRESULT CALLBACK WindowProc(HWND window, UINT message, WPARAM wparam,
                                     LPARAM lparam) {
    Monitor* monitor = reinterpret_cast<Monitor*>(
        GetWindowLongPtrW(window, GWLP_USERDATA));
    if (message == WM_NCCREATE) {
      auto* create = reinterpret_cast<CREATESTRUCTW*>(lparam);
      monitor = static_cast<Monitor*>(create->lpCreateParams);
      SetWindowLongPtrW(window, GWLP_USERDATA,
                        reinterpret_cast<LONG_PTR>(monitor));
    }
    if (monitor && message == WM_TIMER && wparam == kStopTimerId) {
      if (WaitForSingleObject(monitor->stop_event_, 0) == WAIT_OBJECT_0) {
        PostQuitMessage(0);
        return 0;
      }
    }
    if (monitor && message == WM_TIMER && wparam == kTimerId) {
      monitor->CheckWeather();
    }
    if (monitor && message == WM_TIMER && wparam == kAnimationTimerId) {
      monitor->AnimateTrayIcon();
    }
    if (message == kTrayMessage && lparam == WM_LBUTTONDBLCLK) {
      monitor->OpenApplication();
    }
    if (message == kTrayMessage && lparam == WM_RBUTTONUP) {
      monitor->ShowTrayMenu();
    }
    if (message == WM_COMMAND) {
      switch (LOWORD(wparam)) {
        case kOpenCommand:
          monitor->OpenApplication();
          break;
        case kExitCommand:
          if (HWND application_window =
                  FindWindowW(L"FLUTTER_RUNNER_WIN32_WINDOW", nullptr)) {
            PostMessageW(application_window, kExitApplicationMessage, 0, 0);
          }
          SetEvent(monitor->stop_event_);
          PostQuitMessage(0);
          break;
      }
    }
    if (message == WM_DESTROY && monitor) {
      Shell_NotifyIconW(NIM_DELETE, &monitor->tray_icon_);
      KillTimer(window, kTimerId);
      KillTimer(window, kStopTimerId);
      KillTimer(window, kAnimationTimerId);
      if (monitor->stop_event_) {
        CloseHandle(monitor->stop_event_);
        monitor->stop_event_ = nullptr;
      }
      if (monitor->mutex_) {
        ReleaseMutex(monitor->mutex_);
        CloseHandle(monitor->mutex_);
        monitor->mutex_ = nullptr;
      }
    }
    return DefWindowProcW(window, message, wparam, lparam);
  }

  void CheckWeather() {
    std::wstring body;
    if (!FetchWeather(latitude_, longitude_, &body)) return;
    const double gust = FindNumber(body, L"wind_gusts_10m", -1);
    const double rain = FindNumber(body, L"precipitation", -1);
    const double pressure = FindNumber(body, L"surface_pressure", -1);
    const bool severe = gust >= 60 || rain >= 20 || pressure > 0 && pressure < 990;
    if (!severe || severe == last_severe_) return;
    last_severe_ = severe;
    NOTIFYICONDATAW icon = {};
    icon.cbSize = sizeof(icon);
    icon.hWnd = window_;
    icon.uID = 1;
    icon.uFlags = NIF_INFO;
    icon.dwInfoFlags = NIIF_WARNING;
    wcscpy_s(icon.szInfoTitle, L"VortexGuard: alerta meteorológico");
    wcscpy_s(icon.szInfo,
             L"Monitor em segundo plano detectou condições severas. "
             L"Consulte alertas oficiais.");
    Shell_NotifyIconW(NIM_MODIFY, &icon);
  }

  void AnimateTrayIcon() {
    tray_animation_frame_ = !tray_animation_frame_;
    tray_icon_.hIcon = LoadIconW(
        GetModuleHandleW(nullptr), MAKEINTRESOURCEW(IDI_APP_ICON));
    tray_icon_.uFlags = NIF_ICON | NIF_TIP;
    Shell_NotifyIconW(NIM_MODIFY, &tray_icon_);
  }

  void OpenApplication() {
    HWND application_window = FindWindowW(L"FLUTTER_RUNNER_WIN32_WINDOW",
                                          nullptr);
    if (application_window) {
      if (IsIconic(application_window)) {
        ShowWindow(application_window, SW_RESTORE);
      } else {
        ShowWindow(application_window, SW_SHOWNORMAL);
      }
      SetForegroundWindow(application_window);
      return;
    }

    wchar_t path[MAX_PATH] = {};
    const DWORD length =
        GetModuleFileNameW(nullptr, path, ARRAYSIZE(path));
    if (length == 0 || length >= ARRAYSIZE(path)) {
      ShowOpenError();
      return;
    }
    wchar_t* separator = wcsrchr(path, L'\\');
    if (!separator) {
      ShowOpenError();
      return;
    }
    const std::wstring directory(path, separator - path);
    wcscpy_s(separator + 1, ARRAYSIZE(path) - (separator + 1 - path),
             L"vortex_guard_app.exe");
    const HINSTANCE result =
        ShellExecuteW(nullptr, L"open", path, nullptr, directory.c_str(),
                      SW_SHOWNORMAL);
    if (reinterpret_cast<INT_PTR>(result) <= 32) {
      ShowOpenError();
    }
  }

  void ShowOpenError() {
    NOTIFYICONDATAW icon = {};
    icon.cbSize = sizeof(icon);
    icon.hWnd = window_;
    icon.uID = 1;
    icon.uFlags = NIF_INFO;
    icon.dwInfoFlags = NIIF_ERROR;
    wcscpy_s(icon.szInfoTitle, L"VortexGuard");
    wcscpy_s(icon.szInfo,
             L"Não foi possível abrir o aplicativo. "
             L"Verifique se o executável está instalado.");
    Shell_NotifyIconW(NIM_MODIFY, &icon);
  }

  void ShowTrayMenu() {
    POINT point = {};
    GetCursorPos(&point);
    HMENU menu = CreatePopupMenu();
    if (!menu) return;
    AppendMenuW(menu, MF_STRING, kOpenCommand, L"Abrir VortexGuard");
    AppendMenuW(menu, MF_SEPARATOR, 0, nullptr);
    AppendMenuW(menu, MF_STRING, kExitCommand, L"Sair");
    SetForegroundWindow(window_);
    TrackPopupMenu(
        menu, TPM_RIGHTBUTTON | TPM_BOTTOMALIGN, point.x, point.y, 0, window_,
        nullptr);
    DestroyMenu(menu);
  }

  double latitude_;
  double longitude_;
  bool last_severe_ = false;
  bool tray_animation_frame_ = false;
  HANDLE mutex_ = nullptr;
  HANDLE stop_event_ = nullptr;
  HWND window_ = nullptr;
  NOTIFYICONDATAW tray_icon_ = {};
};
}  // namespace

int APIENTRY wWinMain(HINSTANCE, HINSTANCE, wchar_t*, int) {
  int argc = 0;
  LPWSTR* argv = CommandLineToArgvW(GetCommandLineW(), &argc);
  if (argc >= 4 && wcscmp(argv[1], L"--notify") == 0) {
    const bool shown =
        ShowOneShotNotification(argv[2], argv[3], argc >= 5 ? argv[4] : nullptr);
    if (argv) LocalFree(argv);
    return shown ? 0 : 1;
  }
  if (argc >= 2 && wcscmp(argv[1], L"--stop") == 0) {
    HANDLE stop_event = OpenEventW(EVENT_MODIFY_STATE, FALSE, kStopEventName);
    if (stop_event) {
      SetEvent(stop_event);
      CloseHandle(stop_event);
    }
    if (argv) LocalFree(argv);
    return 0;
  }
  if (argc >= 2 && wcscmp(argv[1], L"--status") == 0) {
    HANDLE mutex = OpenMutexW(SYNCHRONIZE, FALSE, kMutexName);
    if (mutex) {
      CloseHandle(mutex);
      if (argv) LocalFree(argv);
      return 0;
    }
    if (argv) LocalFree(argv);
    return 1;
  }
  double latitude = -23.55;
  double longitude = -46.63;
  if (argc >= 3) {
    latitude = wcstod(argv[1], nullptr);
    longitude = wcstod(argv[2], nullptr);
  }
  if (argv) LocalFree(argv);
  Monitor monitor(latitude, longitude);
  return monitor.Start() ? monitor.Run() : 0;
}
