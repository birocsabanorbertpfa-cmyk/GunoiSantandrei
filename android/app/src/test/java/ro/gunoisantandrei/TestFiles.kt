package ro.gunoisantandrei

import java.io.File

/** The real file the app ships and downloads; unit tests run in android/app. */
val naptarJson: String get() = File("../../naptar/naptar.json").readText()
