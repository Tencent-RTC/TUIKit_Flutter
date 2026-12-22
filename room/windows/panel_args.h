#ifndef FLUTTER_PLUGIN_PLATFORM_PANEL_PANEL_ARGS_H_
#define FLUTTER_PLUGIN_PLATFORM_PANEL_PANEL_ARGS_H_

#include <flutter/encodable_value.h>

namespace platform_panel {

inline const flutter::EncodableValue* FindArg(const flutter::EncodableMap& args,
                                              const char* key) {
  auto found = args.find(flutter::EncodableValue(key));
  return found == args.end() ? nullptr : &found->second;
}

inline bool ReadDouble(const flutter::EncodableMap& args,
                       const char* key,
                       double* out) {
  const flutter::EncodableValue* value = FindArg(args, key);
  if (value == nullptr) {
    return false;
  }
  if (const auto* real = std::get_if<double>(value)) {
    *out = *real;
    return true;
  }
  if (const auto* small_int = std::get_if<int32_t>(value)) {
    *out = static_cast<double>(*small_int);
    return true;
  }
  if (const auto* big_int = std::get_if<int64_t>(value)) {
    *out = static_cast<double>(*big_int);
    return true;
  }
  return false;
}

}  // namespace platform_panel

#endif  // FLUTTER_PLUGIN_PLATFORM_PANEL_PANEL_ARGS_H_
