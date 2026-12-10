package com.sundaram.germanreminder.app

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

object SupportLinks {
    fun handle(activity: Activity, call: MethodCall, result: MethodChannel.Result) {
        val intent = when (call.method) {
            "composeDeletionEmail" -> {
                val body = call.argument<String>("body")
                if (body == null || body.length > 2000) {
                    result.error("invalid-request", "Invalid email request", null)
                    return
                }
                Intent(Intent.ACTION_SENDTO, Uri.parse(
                    "mailto:charmingshriram@gmail.com?subject=" +
                    Uri.encode("German Reminder account deletion request") + "&body=" + Uri.encode(body)))
            }
            "openPrivacyPolicy" -> Intent(Intent.ACTION_VIEW, Uri.parse(
                "https://github.com/ShriramSundaram/germanreminder/blob/main/privacy-policy.md"))
            "openDeletionHelp" -> Intent(Intent.ACTION_VIEW, Uri.parse(
                "https://github.com/ShriramSundaram/germanreminder/blob/main/delete-account.md"))
            else -> { result.notImplemented(); return }
        }
        try {
            activity.startActivity(intent)
            result.success(true)
        } catch (_: ActivityNotFoundException) {
            result.success(false)
        } catch (_: SecurityException) {
            result.success(false)
        }
    }
}
