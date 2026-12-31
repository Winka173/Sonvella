#include "store_bridge.h"

#include <flutter/standard_method_codec.h>
#include <shobjidl_core.h>
#include <winrt/Windows.Foundation.Collections.h>
#include <winrt/Windows.Foundation.h>
#include <winrt/Windows.System.Threading.h>
#include <winrt/Windows.Networking.Connectivity.h>
#include <winrt/Windows.Services.Store.h>

#include <chrono>
#include <cmath>
#include <cstdint>
#include <string>
#include <utility>
#include <vector>

namespace {

using flutter::EncodableList;
using flutter::EncodableMap;
using flutter::EncodableValue;
using Result = flutter::MethodResult<EncodableValue>;
using namespace winrt;
using namespace winrt::Windows::Services::Store;

struct Plan {
  const char* id;        // The base plan id the Dart side knows.
  const wchar_t* store;  // The add-on's Store ID in Partner Center.
};
constexpr Plan kPlans[] = {{"monthly", L"9P39V650JKJF"},
                           {"yearly", L"9NGV390G31HH"}};

StoreContext Context(HWND window) {
  auto context = StoreContext::GetDefault();
  // A desktop app has to name the window the purchase dialog belongs to.
  check_hresult(context.as<IInitializeWithWindow>()->Initialize(window));
  return context;
}

bool Online() {
  using namespace winrt::Windows::Networking::Connectivity;
  try {
    auto profile = NetworkInformation::GetInternetConnectionProfile();
    return profile && profile.GetNetworkConnectivityLevel() ==
                          NetworkConnectivityLevel::InternetAccess;
  } catch (...) {
    return false;
  }
}

// An add-on licence is named "<Store ID>/<SKU>". Windows keeps licences on the
// PC, so an active subscription still counts without a connection; it stops
// counting when the paid period is over.
bool Owns(StoreAppLicense const& license) {
  if (!license) return false;
  for (auto const& entry : license.AddOnLicenses()) {
    auto addon = entry.Value();
    if (!addon.IsActive() || addon.ExpirationDate() <= clock::now()) continue;
    const std::wstring sku{addon.SkuStoreId()};
    for (auto const& plan : kPlans) {
      const std::wstring store{plan.store};
      if (sku == store || sku.rfind(store + L"/", 0) == 0) return true;
    }
  }
  return false;
}

// Older Windows versions give the price only as text ("US$4.99", "79.000 ₫").
int64_t Micros(const std::wstring& text) {
  std::wstring digits;
  size_t decimals = 0;
  bool after = false;
  for (size_t i = 0; i < text.size(); ++i) {
    const wchar_t c = text[i];
    if (c >= L'0' && c <= L'9') {
      digits += c;
      if (after) ++decimals;
    } else if ((c == L'.' || c == L',') && !digits.empty()) {
      size_t run = 0;
      while (i + 1 + run < text.size() && text[i + 1 + run] >= L'0' &&
             text[i + 1 + run] <= L'9') {
        ++run;
      }
      // Three digits after the mark are thousands, one or two are cents.
      after = run == 1 || run == 2;
      decimals = 0;
    }
  }
  if (digits.empty() || digits.size() > 12) return 0;
  double value = std::stod(digits);
  for (size_t i = 0; i < decimals; ++i) value /= 10;
  return std::llround(value * 1000000);
}

int64_t PriceMicros(StorePrice const& price, hstring const& shown) {
  if (auto exact = price.try_as<IStorePrice2>()) {
    try {
      const std::wstring text{exact.UnformattedRecurrencePrice()};
      if (!text.empty()) {
        const double value = std::stod(text);
        if (value > 0) return std::llround(value * 1000000);
      }
    } catch (...) {
      // Fall back to the formatted price.
    }
  }
  return Micros(std::wstring{shown});
}

std::string Period(StoreSubscriptionInfo const& info) {
  const auto count = std::to_string(info.BillingPeriod());
  switch (info.BillingPeriodUnit()) {
    case StoreDurationUnit::Year:
      return "P" + count + "Y";
    case StoreDurationUnit::Month:
      return "P" + count + "M";
    case StoreDurationUnit::Week:
      return "P" + count + "W";
    default:
      return "P" + count + "D";
  }
}

// true: subscribed. false: the store was reachable and knows no active
// subscription. null: unknown (offline, or the app did not come from the Store).
fire_and_forget Entitled(HWND window, std::shared_ptr<Result> result) {
  EncodableValue answer;
  try {
    auto context = Context(window);
    const bool owned = Owns(co_await context.GetAppLicenseAsync());
    if (owned) {
      answer = EncodableValue(true);
    } else if (Online()) {
      answer = EncodableValue(false);
    }
  } catch (...) {
    answer = EncodableValue();
  }
  result->Success(answer);
}

fire_and_forget Offer(HWND window, std::shared_ptr<Result> result) {
  if (!Online()) {
    result->Error("offline");
    co_return;
  }
  EncodableList plans;
  try {
    auto context = Context(window);
    auto kinds = single_threaded_vector<hstring>({L"Durable"});
    auto query = co_await context.GetAssociatedStoreProductsAsync(kinds);
    check_hresult(query.ExtendedError());
    for (auto const& entry : query.Products()) {
      auto product = entry.Value();
      for (auto const& plan : kPlans) {
        if (product.StoreId() != plan.store) continue;
        for (auto const& sku : product.Skus()) {
          if (!sku.IsSubscription() || sku.IsTrial()) continue;
          auto price = sku.Price();
          hstring shown = price.FormattedRecurrencePrice();
          if (shown.empty()) shown = price.FormattedPrice();
          const auto micros = PriceMicros(price, shown);
          if (micros <= 0) continue;
          plans.push_back(EncodableValue(EncodableMap{
              {EncodableValue("id"), EncodableValue(plan.id)},
              {EncodableValue("price"), EncodableValue(to_string(shown))},
              {EncodableValue("micros"), EncodableValue(micros)},
              {EncodableValue("currency"),
               EncodableValue(to_string(price.CurrencyCode()))},
              {EncodableValue("period"),
               EncodableValue(Period(sku.SubscriptionInfo()))},
          }));
          break;
        }
      }
    }
  } catch (...) {
    plans.clear();
  }
  if (plans.empty()) {
    result->Success(EncodableValue());
  } else {
    result->Success(EncodableValue(EncodableMap{
        {EncodableValue("title"), EncodableValue("Sonvella Premium")},
        {EncodableValue("plans"), EncodableValue(plans)},
    }));
  }
}

fire_and_forget Purchase(HWND window, hstring store,
                         std::shared_ptr<Result> result) {
  std::string status = "unavailable";
  apartment_context ui;
  try {
    auto context = Context(window);
    auto purchase = co_await context.RequestPurchaseAsync(store);
    switch (purchase.Status()) {
      case StorePurchaseStatus::Succeeded:
      case StorePurchaseStatus::AlreadyPurchased:
        status = "active";
        // The licence can reach this PC a moment after the payment, and the
        // app asks for it right after this answer.
        for (int i = 0; i < 6; ++i) {
          if (Owns(co_await context.GetAppLicenseAsync())) break;
          co_await resume_after(std::chrono::seconds(1));
          co_await ui;
        }
        break;
      case StorePurchaseStatus::NotPurchased:
        status = "cancelled";
        break;
      case StorePurchaseStatus::NetworkError:
        status = "offline";
        break;
      default:
        break;
    }
  } catch (...) {
    status = "unavailable";
  }
  if (status == "unavailable" && !Online()) status = "offline";
  result->Success(EncodableValue(status));
}

// The Store's own rating dialog over the app's window (Windows 10 1809 and
// later). "done", "canceled", "offline" or "unavailable"; never throws.
fire_and_forget Review(HWND window, std::shared_ptr<Result> result) {
  std::string answer = "unavailable";
  apartment_context ui;
  try {
    auto context = Context(window);
    // A copy that did not come from the Store has no page to rate.
    auto license = co_await context.GetAppLicenseAsync();
    if (license && license.IsActive()) {
      auto rated = co_await context.RequestRateAndReviewAppAsync();
      switch (rated.Status()) {
        case StoreRateAndReviewStatus::Succeeded:
          answer = "done";
          break;
        case StoreRateAndReviewStatus::CanceledByUser:
          answer = "canceled";
          break;
        case StoreRateAndReviewStatus::NetworkError:
          answer = "offline";
          break;
        default:
          break;
      }
    }
  } catch (...) {
    answer = "unavailable";
  }
  co_await ui;
  result->Success(EncodableValue(answer));
}

std::string Text(const EncodableValue* arguments, const char* key) {
  const auto* map = std::get_if<EncodableMap>(arguments);
  if (!map) return "";
  auto found = map->find(EncodableValue(key));
  if (found == map->end()) return "";
  const auto* text = std::get_if<std::string>(&found->second);
  return text ? *text : "";
}

}  // namespace

StoreBridge::StoreBridge(flutter::FlutterEngine* engine, HWND window)
    : channel_(std::make_unique<flutter::MethodChannel<EncodableValue>>(
          engine->messenger(), "studio.sonvella/store-content",
          &flutter::StandardMethodCodec::GetInstance())) {
  channel_->SetMethodCallHandler([window](const auto& call, auto reply) {
    std::shared_ptr<Result> result = std::move(reply);
    const auto& method = call.method_name();
    if (method == "entitled") {
      Entitled(window, result);
    } else if (method == "review") {
      Review(window, result);
    } else if (method == "offer") {
      Offer(window, result);
    } else if (method == "purchase") {
      const auto chosen = Text(call.arguments(), "basePlan");
      for (auto const& plan : kPlans) {
        if (chosen == plan.id) {
          Purchase(window, hstring{plan.store}, result);
          return;
        }
      }
      result->Success(EncodableValue("unavailable"));
    } else if (method == "disk") {
      const auto* path = std::get_if<std::string>(call.arguments());
      ULARGE_INTEGER free{};
      if (path &&
          ::GetDiskFreeSpaceExW(to_hstring(*path).c_str(), &free, nullptr,
                                nullptr)) {
        result->Success(
            EncodableValue(static_cast<int64_t>(free.QuadPart)));
      } else {
        result->Success(EncodableValue());
      }
    } else {
      result->NotImplemented();
    }
  });
}
