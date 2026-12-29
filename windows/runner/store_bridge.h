#ifndef RUNNER_STORE_BRIDGE_H_
#define RUNNER_STORE_BRIDGE_H_

#include <flutter/encodable_value.h>
#include <flutter/flutter_engine.h>
#include <flutter/method_channel.h>
#include <windows.h>

#include <memory>

// Sonvella Premium through the Microsoft Store: the monthly and yearly
// subscription add-ons, on the same channel as the Android and Apple bridges.
// The collections themselves are downloaded in lib/content/windows_packs.dart.
class StoreBridge {
 public:
  StoreBridge(flutter::FlutterEngine* engine, HWND window);

 private:
  std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>> channel_;
};

#endif  // RUNNER_STORE_BRIDGE_H_
