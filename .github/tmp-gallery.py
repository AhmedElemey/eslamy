# TEMP: only in the CI checkout. Adds a screen that draws the widgets at many sizes.
p='android/app/src/main/kotlin/com/eslamy/eslamy/EslamyWidgetProvider.kt'; s=open(p).read()
def sub(a,b):
    global s; assert a in s,a; s=s.replace(a,b,1)
sub('    private fun views(\n','    internal var forced: Pair<Int, Int>? = null\n    internal fun gallery(c: Context, id: Int): RemoteViews { val d = HomeWidgetPlugin.getData(c); val n = System.currentTimeMillis(); return views(c, AppWidgetManager.getInstance(c), id, d, timeline(d, n), n) }\n\n    private fun views(\n')
sub('        val options = manager.getAppWidgetOptions(id)\n','        forced?.let { return it }\n        val options = manager.getAppWidgetOptions(id)\n')
open(p,'w').write(s)
open('android/app/src/main/kotlin/com/eslamy/eslamy/TmpGallery.kt','w').write('''package com.eslamy.eslamy
import android.app.Activity
import android.content.Context
import android.os.Bundle
import android.widget.*
class TmpGallery : Activity() {
    override fun onCreate(b: Bundle?) {
        super.onCreate(b)
        val d = resources.displayMetrics.density
        val col = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL; setBackgroundColor(0xFF8899AA.toInt()); setPadding(0, (30 * d).toInt(), 0, 0) }
        val pages = listOf(
            "prayer 250 72,prayer 275 100,prayer 350 100,ayah 275 100,dua 350 80,hijri 250 72,prayer 180 100,ayah 180 100",
            "prayer 275 180,ayah 275 180,dua 350 130,hijri 275 180",
            "ayah 200 180,prayer 200 180,prayer 350 180,hijri 180 110")
        pages[intent.getIntExtra("page", 0)].split(",").forEachIndexed { i, x ->
            val (k, w, h) = x.split(" ")
            val p = EslamyPrayerWidgetProvider(); p.forced = Pair(w.toInt(), h.toInt()); val id = 9000 + i
            getSharedPreferences("eslamy_widget_rotation", Context.MODE_PRIVATE).edit().putString("shown_$id", k).commit()
            val f = FrameLayout(this)
            f.addView(p.gallery(this, id).apply(this, f))
            col.addView(f, LinearLayout.LayoutParams((w.toInt() * d).toInt(), (h.toInt() * d).toInt()).apply { bottomMargin = (6 * d).toInt(); leftMargin = (10 * d).toInt() })
        }
        setContentView(col)
    }
}
''')
p='android/app/src/main/AndroidManifest.xml'; m=open(p).read(); i=m.index('<receiver'); m=m[:i]+'<activity android:name=".TmpGallery" android:exported="true" android:theme="@android:style/Theme.NoTitleBar" />\n        '+m[i:]; open(p,'w').write(m)
