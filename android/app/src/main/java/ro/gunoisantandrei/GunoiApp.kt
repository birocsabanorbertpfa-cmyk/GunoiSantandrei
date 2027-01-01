package ro.gunoisantandrei

import android.app.Application
import ro.gunoisantandrei.data.CalendarStore
import ro.gunoisantandrei.data.RefreshWorker
import java.io.File

class GunoiApp : Application() {
    lateinit var store: CalendarStore
        private set

    override fun onCreate() {
        super.onCreate()
        store = CalendarStore(
            saved = File(filesDir, "naptar.json"),
            bundled = assets.open("naptar.json").bufferedReader().use { it.readText() },
        )
        RefreshWorker.schedule(this)
    }
}
