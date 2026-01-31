package com.razrdice.razr_dice

import com.hcoderlee.subscreen.sub_screen.MultiDisplayFlutterActivity

class MainActivity : MultiDisplayFlutterActivity() {

    override fun getSubScreenEntryPoint(): String {
        return "coverDisplayEntry"
    }
}
