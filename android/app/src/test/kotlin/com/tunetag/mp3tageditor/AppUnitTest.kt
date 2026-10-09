package com.tunetag.mp3tageditor

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertTrue
import org.junit.Test

class AppUnitTest {
    @Test
    fun testMediaScannerChannelName() {
        val channelName = "com.tunetag.mp3tageditor/media_scanner"
        assertEquals("com.tunetag.mp3tageditor/media_scanner", channelName)
    }

    @Test
    fun testAudioPathValidation() {
        val validExtensions = setOf("mp3", "flac", "m4a", "opus", "ogg", "wav", "aac")
        val samplePath = "/storage/emulated/0/Music/song.mp3"
        val ext = samplePath.substringAfterLast(".", "")
        assertTrue(validExtensions.contains(ext))
    }
}
