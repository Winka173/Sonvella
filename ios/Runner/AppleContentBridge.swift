import Foundation
#if os(macOS)
import FlutterMacOS
#else
import Flutter
#endif
import StoreKit

#if canImport(BackgroundAssets) && compiler(>=6.2)
import BackgroundAssets
import System
#endif

@MainActor
final class AppleContentBridge {
  static func install(on messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "studio.sonvella/store-content", binaryMessenger: messenger)
    #if canImport(BackgroundAssets) && compiler(>=6.2)
    if #available(iOS 26.4, macOS 26.4, *),
       Bundle.main.object(forInfoDictionaryKey: "BAHasManagedAssetPacks") as? Bool == true,
       Bundle.main.object(forInfoDictionaryKey: "BAUsesAppleHosting") as? Bool == true,
       let appGroup = Bundle.main.object(forInfoDictionaryKey: "BAAppGroupID") as? String,
       FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroup) != nil {
      let bridge = AppleManagedContent()
      channel.setMethodCallHandler { call, result in
        Task { @MainActor in await bridge.handle(call, result) }
      }
      return
    }
    #endif
    channel.setMethodCallHandler { call, result in
      if call.method == "catalog" { result(nil) }
      else { result(FlutterMethodNotImplemented) }
    }
  }
}

#if canImport(BackgroundAssets) && compiler(>=6.2)
@available(iOS 26.4, macOS 26.4, *)
@MainActor
private final class AppleManagedContent {
  private let manager = AssetPackManager.shared
  private var tasks: [String: Task<Void, Never>] = [:]
  private var statuses: [String: [String: Any]] = [:]
  private var progressByPack: [String: Progress] = [:]
  private var cancelling: Set<String> = []
  private let catalogId = "sonvella-catalog"
  private let catalogFile = FilePath("sonvella/catalog.json")
  private let updates = Bundle.main.object(forInfoDictionaryKey: "SonvellaCatalogUpdates") as? Bool == true
  private var cachedCatalog: URL? {
    FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first?
      .appendingPathComponent("sonvella-store-catalog.json")
  }

  func handle(_ call: FlutterMethodCall, _ result: @escaping FlutterResult) async {
    do {
      switch call.method {
      case "catalog":
        guard let catalog = Bundle.main.url(forResource: "store-catalog", withExtension: "json") else {
          result(nil)
          return
        }
        let bytes = try await Task.detached { try Data(contentsOf: catalog, options: .mappedIfSafe) }.value
        guard bytes.count <= 32 * 1024 * 1024 else { throw BridgeError.invalidInput }
        var metadata: [String: Any] = ["platform": "apple", "updates": updates,
                                       "bytes": FlutterStandardTypedData(bytes: bytes)]
        if updates, let url = cachedCatalog,
           let cached = try? await Task.detached(operation: { try Data(contentsOf: url, options: .mappedIfSafe) }).value,
           cached.count <= 32 * 1024 * 1024 {
          metadata["cached"] = FlutterStandardTypedData(bytes: cached)
        }
        result(metadata)
      case "updateCandidate":
        guard updates else { throw BridgeError.invalidInput }
        try await manager.checkForUpdates()
        let pack = try await manager.assetPack(withID: catalogId)
        try await manager.ensureLocalAvailability(of: pack, requireLatestVersion: true)
        let bytes = try manager.contents(at: catalogFile, searchingInAssetPackWithID: catalogId)
        guard bytes.count <= 32 * 1024 * 1024 else { throw BridgeError.invalidInput }
        result(FlutterStandardTypedData(bytes: bytes))
      case "activateCandidate":
        let args = try arguments(call)
        let ids = try packIds(args["packs"])
        let known = try await manager.allAssetPacks
        guard updates, Set(ids).isSubset(of: Set(known.map(\.id))),
              let destination = cachedCatalog,
              let candidate = args["bytes"] as? FlutterStandardTypedData,
              candidate.data == (try manager.contents(at: catalogFile, searchingInAssetPackWithID: catalogId))
        else { throw BridgeError.invalidInput }
        let bytes = candidate.data
        try await Task.detached { try bytes.write(to: destination, options: .atomic) }.value
        result(nil)
      case "status":
        let args = try arguments(call)
        let ids = try packIds(args["packs"])
        var values: [String: [String: Any]] = [:]
        for id in ids {
          var current = await localStatus(id)
          if args["online"] as? Bool == true && current["state"] as? String != "ready" {
            let pack = try await manager.assetPack(withID: id)
            current["total"] = pack.downloadSize
          }
          values[id] = current
        }
        result(values)
      case "request":
        for id in try packIds(call.arguments) where !manager.assetPackIsAvailableLocally(withID: id) {
          request(id)
        }
        result(nil)
      case "cancel":
        for id in try packIds(call.arguments) {
          if let progress = progressByPack[id], progress.isCancellable {
            cancelling.insert(id)
            progress.cancel()
          }
        }
        result(nil)
      case "remove":
        let id = try packId(call.arguments)
        guard tasks[id] == nil else { throw BridgeError.invalidInput }
        try await manager.remove(assetPackWithID: id)
        statuses[id] = nil
        result(nil)
      case "read":
        let args = try arguments(call)
        let id = try packId(args["pack"])
        guard let path = args["path"] as? String,
          path.range(of: #"^sonvella/audio/[a-f0-9]{64}[.](wav|flac)$"#, options: .regularExpression) != nil,
          let size = args["maxBytes"] as? Int, (44...32 * 1024 * 1024).contains(size)
        else { throw BridgeError.invalidInput }
        let manager = self.manager
        let bytes = try await Task.detached {
          try manager.contents(at: FilePath(path), searchingInAssetPackWithID: id)
        }.value
        result(bytes.count == size ? FlutterStandardTypedData(bytes: bytes) : nil)
      case "path":
        // Long FLAC beds and music stream from the pack file instead of a
        // copy in memory. Background Assets keeps downloaded packs as files
        // in the app group container, readable by the app; Dart still checks
        // size, header and SHA-256 before it plays anything.
        let args = try arguments(call)
        let id = try packId(args["pack"])
        guard let path = args["path"] as? String,
          path.range(of: #"^sonvella/audio/[a-f0-9]{64}[.](wav|flac)$"#, options: .regularExpression) != nil,
          let size = (args["bytes"] as? NSNumber)?.int64Value, (44...512 * 1024 * 1024).contains(size),
          manager.assetPackIsAvailableLocally(withID: id)
        else { throw BridgeError.invalidInput }
        let url = try manager.url(for: FilePath(path))
        let values = try url.resourceValues(forKeys: [.isRegularFileKey, .fileSizeKey])
        result(url.isFileURL && values.isRegularFile == true && Int64(values.fileSize ?? -1) == size
          ? url.path : nil)
      case "entitled":
        guard let id = call.arguments as? String else { throw BridgeError.invalidInput }
        result(await entitled(id))
      case "disk":
        let documents = URL(fileURLWithPath: NSHomeDirectory(), isDirectory: true)
        let values = try documents.resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey])
        result(values.volumeAvailableCapacityForImportantUsage)
      case "offer", "purchase":
        // One subscription group sells Premium monthly and yearly as two
        // products; the app names the plan by Play's base plan id.
        let args = try arguments(call)
        guard let id = args["product"] as? String, let plans = Self.plans[id] else {
          result(nil)
          return
        }
        let products = try await Product.products(for: Array(plans.values))
          .filter { $0.type == .autoRenewable && plans.values.contains($0.id) }
        if call.method == "offer" {
          let offered: [[String: Any]] = products.compactMap { product in
            guard let plan = plans.first(where: { $0.value == product.id })?.key,
                  let period = Self.period(product.subscription?.subscriptionPeriod) else { return nil }
            return [
              "id": plan,
              "price": product.displayPrice,
              "micros": NSDecimalNumber(decimal: product.price * 1_000_000).int64Value,
              "currency": product.priceFormatStyle.currencyCode,
              "period": period,
            ]
          }
          let title = products.first(where: { $0.id == id })?.displayName ?? products.first?.displayName
          result(offered.isEmpty || title == nil ? nil : ["title": title!, "plans": offered])
          return
        }
        guard let plan = args["basePlan"] as? String, let productId = plans[plan],
              let product = products.first(where: { $0.id == productId }) else {
          result(nil)
          return
        }
        switch try await product.purchase() {
        case .success(.verified(let transaction)) where transaction.productID == productId:
          await transaction.finish()
          result(await entitled(id) ? "active" : "unavailable")
        case .pending:
          result("pending")
        case .userCancelled:
          result("cancelled")
        default:
          result("unavailable")
        }
      case "restore":
        try await AppStore.sync()
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    } catch {
      result(FlutterError(code: "store_content", message: String(describing: type(of: error)), details: nil))
    }
  }

  private func localStatus(_ id: String) async -> [String: Any] {
    let flags = await manager.localStatus(ofAssetPackWithID: id)
    if manager.assetPackIsAvailableLocally(withID: id) {
      return ["state": flags.contains(.outOfDate) ? "updateAvailable" : "ready"]
    }
    if let status = statuses[id] { return status }
    return ["state": flags.contains(.downloading) ? "downloading" : "missing"]
  }

  private func request(_ id: String) {
    guard tasks[id] == nil else { return }
    statuses[id] = ["state": "queued"]
    let events = manager.statusUpdates(forAssetPackWithID: id)
    let observer = Task {
      for await event in events {
        switch event {
        case .began:
          statuses[id] = ["state": "downloading"]
        case .downloading(_, let progress):
          progressByPack[id] = progress
          statuses[id] = ["state": "downloading",
                          "received": progress.completedUnitCount,
                          "total": progress.totalUnitCount,
                          "cancellable": progress.isCancellable]
        case .paused:
          statuses[id] = ["state": "paused"]
        case .finished:
          statuses[id] = ["state": "ready"]
        case .failed:
          statuses[id] = ["state": "failed"]
        @unknown default:
          break
        }
      }
    }
    tasks[id] = Task {
      defer {
        observer.cancel()
        progressByPack[id] = nil
        cancelling.remove(id)
        tasks[id] = nil
      }
      do {
        let pack = try await manager.assetPack(withID: id)
        try await manager.ensureLocalAvailability(of: pack)
        statuses[id] = nil
      } catch {
        statuses[id] = ["state": cancelling.contains(id) ? "cancelled" : "failed"]
      }
    }
  }

  /// Premium's plans on the App Store, keyed by the catalog's product id:
  /// base plan id to App Store product id (one subscription group).
  static let plans: [String: [String: String]] = [
    "sonvella_premium_monthly": [
      "monthly": "sonvella_premium_monthly",
      "yearly": "sonvella_premium_yearly",
    ],
  ]

  /// "P1M", "P1Y": the period in ISO 8601, as Play reports it.
  static func period(_ value: Product.SubscriptionPeriod?) -> String? {
    guard let value else { return nil }
    switch value.unit {
    case .day: return "P\(value.value)D"
    case .week: return "P\(value.value)W"
    case .month: return "P\(value.value)M"
    case .year: return "P\(value.value)Y"
    @unknown default: return nil
    }
  }

  /// Any active plan of the product's group unlocks its packs.
  private func entitled(_ id: String) async -> Bool {
    let accepted = Set(Self.plans[id]?.values.map { $0 } ?? [id])
    func active(_ entry: VerificationResult<Transaction>?) -> Bool {
      guard case .verified(let transaction) = entry,
            accepted.contains(transaction.productID), transaction.productType == .autoRenewable,
            transaction.revocationDate == nil, !transaction.isUpgraded,
            let expiration = transaction.expirationDate, expiration > Date() else { return false }
      return true
    }
    for await entry in Transaction.currentEntitlements where active(entry) {
      return true
    }
    // On a Mac (iPad app) currentEntitlements came back empty right after a
    // successful yearly purchase in the Xcode StoreKit environment, while
    // Transaction.all held it; ask for each plan's latest transaction too.
    for product in accepted where active(await Transaction.latest(for: product)) {
      return true
    }
    return false
  }

  private func arguments(_ call: FlutterMethodCall) throws -> [String: Any] {
    guard let args = call.arguments as? [String: Any] else { throw BridgeError.invalidInput }
    return args
  }

  private func packId(_ value: Any?) throws -> String {
    guard let id = value as? String,
          id.range(of: #"^[a-z][a-z0-9.-]{0,79}$"#, options: .regularExpression) != nil
    else { throw BridgeError.invalidInput }
    return id
  }

  private func packIds(_ value: Any?) throws -> [String] {
    guard let ids = value as? [String], (1...200).contains(ids.count) else { throw BridgeError.invalidInput }
    return try ids.map { try packId($0) }
  }

  private enum BridgeError: Error { case invalidInput }
}
#endif
