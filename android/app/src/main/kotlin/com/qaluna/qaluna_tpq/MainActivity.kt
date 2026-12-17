package com.qaluna.qaluna_tpq

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Intent
import android.provider.ContactsContract.CommonDataKinds.Phone
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {
    private var pendingContact: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "qaluna/contact_picker")
            .setMethodCallHandler { call, result ->
                if (call.method == "pickPhone") pickPhone(result) else result.notImplemented()
            }
    }

    // The system picker grants one-time access to the chosen number only, so
    // the app does not need READ_CONTACTS.
    @Suppress("DEPRECATION")
    private fun pickPhone(result: MethodChannel.Result) {
        pendingContact?.success(null)
        pendingContact = result
        try {
            startActivityForResult(Intent(Intent.ACTION_PICK, Phone.CONTENT_URI), PICK_PHONE)
        } catch (e: ActivityNotFoundException) {
            pendingContact = null
            result.error("NO_CONTACT_APP", "No contacts app available", null)
        }
    }

    @Deprecated("Deprecated in Java")
    @Suppress("DEPRECATION")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode != PICK_PHONE) {
            super.onActivityResult(requestCode, resultCode, data)
            return
        }
        val result = pendingContact ?: return
        pendingContact = null
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            result.success(null)
            return
        }
        try {
            val columns = arrayOf(Phone.DISPLAY_NAME, Phone.NUMBER)
            val picked = contentResolver.query(uri, columns, null, null, null)?.use { c ->
                if (c.moveToFirst()) mapOf("name" to c.getString(0), "phone" to c.getString(1)) else null
            }
            result.success(picked)
        } catch (e: Exception) {
            result.error("READ_FAILED", e.message, null)
        }
    }

    companion object {
        private const val PICK_PHONE = 4711
    }
}
