package studio.sonvella.sonvella

import android.app.Activity
import android.content.Context
import android.net.ConnectivityManager
import android.net.NetworkCapabilities
import android.os.Handler
import android.os.Looper
import android.util.Base64
import com.android.billingclient.api.AcknowledgePurchaseParams
import com.android.billingclient.api.BillingClient
import com.android.billingclient.api.BillingClientStateListener
import com.android.billingclient.api.BillingFlowParams
import com.android.billingclient.api.BillingResult
import com.android.billingclient.api.PendingPurchasesParams
import com.android.billingclient.api.ProductDetails
import com.android.billingclient.api.Purchase
import com.android.billingclient.api.QueryProductDetailsParams
import com.android.billingclient.api.QueryPurchasesParams
import io.flutter.plugin.common.MethodChannel
import java.security.KeyFactory
import java.security.Signature
import java.security.spec.X509EncodedKeySpec

internal class PlaySubscriptions(private val app: Context, private val window: () -> Activity?) {
    private val handler = Handler(Looper.getMainLooper())
    private val key by lazy {
        runCatching {
            val encoded = app.assets.open("sonvella/play-verification-key.txt").bufferedReader().use { it.readText().trim() }
            KeyFactory.getInstance("RSA").generatePublic(X509EncodedKeySpec(Base64.decode(encoded, Base64.DEFAULT)))
        }.getOrNull()
    }

    private val online: Boolean
        get() {
            val service = app.getSystemService(ConnectivityManager::class.java)
            return service.getNetworkCapabilities(service.activeNetwork)
                ?.hasCapability(NetworkCapabilities.NET_CAPABILITY_VALIDATED) == true
        }

    private fun verified(purchase: Purchase, product: String): Boolean =
        product in purchase.products && runCatching {
            Signature.getInstance("SHA1withRSA").run {
                initVerify(requireNotNull(key))
                update(purchase.originalJson.toByteArray(Charsets.UTF_8))
                verify(Base64.decode(purchase.signature, Base64.DEFAULT))
            }
        }.getOrDefault(false)

    private fun acknowledge(client: BillingClient, purchase: Purchase, completion: (Boolean) -> Unit) {
        if (purchase.isAcknowledged) {
            completion(true)
            return
        }
        val parameters = AcknowledgePurchaseParams.newBuilder()
            .setPurchaseToken(purchase.purchaseToken).build()
        client.acknowledgePurchase(parameters) { completion(it.responseCode == BillingClient.BillingResponseCode.OK) }
    }

    fun entitled(product: String, result: MethodChannel.Result) {
        if (key == null || !online) {
            result.success(null)
            return
        }
        Session(result, 12000, null).connect { session ->
            val query = QueryPurchasesParams.newBuilder().setProductType(BillingClient.ProductType.SUBS).build()
            session.client.queryPurchasesAsync(query) { status, purchases ->
                if (status.responseCode != BillingClient.BillingResponseCode.OK || !online) {
                    session.finish(null)
                    return@queryPurchasesAsync
                }
                val owned = purchases.filter {
                    product in it.products && it.purchaseState == Purchase.PurchaseState.PURCHASED && !it.isSuspended
                }
                val purchase = owned.firstOrNull { verified(it, product) }
                if (owned.isEmpty()) {
                    session.finish(false)
                } else if (purchase == null) {
                    session.finish(null)
                } else {
                    // Play can serve the owned-items query from cache. Require a
                    // successful Play network query before renewing offline access.
                    session.findProduct(product) {
                        acknowledge(session.client, purchase) { approved ->
                            session.finish(if (approved && online) true else null)
                        }
                    }
                }
            }
        }
    }

    /** Every base plan of [product] (monthly, yearly) with Play's localized price. */
    fun offer(product: String, result: MethodChannel.Result) {
        if (!online) {
            result.error("offline", null, null)
            return
        }
        require(key != null)
        Session(result, 12000, null).connect { session ->
            session.findProduct(product) { details ->
                val plans = details.subscriptionOfferDetails.orEmpty()
                    .filter { it.offerId == null }
                    .mapNotNull { plan ->
                        plan.pricingPhases.pricingPhaseList.lastOrNull()?.let { phase ->
                            mapOf(
                                "id" to plan.basePlanId,
                                "price" to phase.formattedPrice,
                                "micros" to phase.priceAmountMicros,
                                "currency" to phase.priceCurrencyCode,
                                "period" to phase.billingPeriod,
                            )
                        }
                    }
                session.finish(if (plans.isEmpty()) null else mapOf("title" to details.name, "plans" to plans))
            }
        }
    }

    fun purchase(product: String, basePlan: String, result: MethodChannel.Result) {
        if (!online) {
            result.success("offline")
            return
        }
        require(key != null)
        Session(result, 180000, "unavailable") { session, response, purchases ->
            if (response.responseCode == BillingClient.BillingResponseCode.USER_CANCELED) {
                session.finish("cancelled")
            } else if (response.responseCode != BillingClient.BillingResponseCode.OK) {
                session.finish("unavailable")
            } else {
                val purchase = purchases.orEmpty().firstOrNull { verified(it, product) }
                when (purchase?.purchaseState) {
                    Purchase.PurchaseState.PENDING -> session.finish("pending")
                    Purchase.PurchaseState.PURCHASED -> acknowledge(session.client, purchase) { approved ->
                        session.finish(if (approved && online) "active" else "unavailable")
                    }
                    else -> session.finish("unavailable")
                }
            }
        }.connect { session ->
            session.findOffer(product, basePlan) { details, offer ->
                // Only a window can show Play's sheet.
                val activity = window() ?: return@findOffer session.finish("unavailable")
                val selection = BillingFlowParams.ProductDetailsParams.newBuilder()
                    .setProductDetails(details).setOfferToken(offer.offerToken).build()
                val flow = BillingFlowParams.newBuilder().setProductDetailsParamsList(listOf(selection)).build()
                val response = session.client.launchBillingFlow(activity, flow)
                if (response.responseCode != BillingClient.BillingResponseCode.OK) session.finish("unavailable")
            }
        }
    }

    private inner class Session(
        private val result: MethodChannel.Result,
        timeout: Long,
        private val unavailable: Any?,
        onPurchase: ((Session, BillingResult, List<Purchase>?) -> Unit)? = null,
    ) {
        private var finished = false
        private val alarm = Runnable { finish(unavailable) }
        val client = BillingClient.newBuilder(app)
            .setListener { response, purchases -> if (!finished) onPurchase?.invoke(this, response, purchases) }
            .enablePendingPurchases(PendingPurchasesParams.newBuilder().enableOneTimeProducts().build())
            .build()

        init { handler.postDelayed(alarm, timeout) }

        fun connect(action: (Session) -> Unit) {
            client.startConnection(object : BillingClientStateListener {
                override fun onBillingServiceDisconnected() = finish(unavailable)
                override fun onBillingSetupFinished(response: BillingResult) {
                    if (finished) return
                    if (response.responseCode == BillingClient.BillingResponseCode.OK) action(this@Session)
                    else finish(unavailable)
                }
            })
        }

        fun findProduct(productId: String, action: (ProductDetails) -> Unit) {
            val product = QueryProductDetailsParams.Product.newBuilder()
                .setProductId(productId).setProductType(BillingClient.ProductType.SUBS).build()
            val query = QueryProductDetailsParams.newBuilder().setProductList(listOf(product)).build()
            client.queryProductDetailsAsync(query) { status, details ->
                if (finished) return@queryProductDetailsAsync
                val selected = details.productDetailsList.firstOrNull { it.productId == productId }
                if (status.responseCode == BillingClient.BillingResponseCode.OK && selected != null) {
                    action(selected)
                } else finish(unavailable)
            }
        }

        /** The base plan's own offer (no developer offer), whose token the purchase uses. */
        fun findOffer(
            productId: String,
            basePlanId: String,
            action: (ProductDetails, ProductDetails.SubscriptionOfferDetails) -> Unit,
        ) {
            findProduct(productId) { selected ->
                val offer = selected.subscriptionOfferDetails?.firstOrNull {
                    it.basePlanId == basePlanId && it.offerId == null
                }
                if (offer != null) action(selected, offer) else finish(unavailable)
            }
        }

        fun finish(value: Any?) {
            if (Looper.myLooper() != Looper.getMainLooper()) {
                handler.post { finish(value) }
                return
            }
            if (finished) return
            finished = true
            handler.removeCallbacks(alarm)
            client.endConnection()
            result.success(if (value == "unavailable" && !online) "offline" else value)
        }
    }
}
