package com.panoramasg.secureaccess.common

import android.net.ConnectivityManager

object GlobalState {
    val application = ConnectivityManager()
    fun log(text: String): Unit = error(text)
}
