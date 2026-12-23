package com.eslamy.eslamy

import android.content.Context
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Typeface
import android.os.Build
import android.text.Layout
import android.text.StaticLayout
import android.text.TextPaint
import android.text.TextUtils

/**
 * Draws an ayah or dua in the app's own Quran font. A home-screen widget can
 * only show text in the phone's fonts, so this one is sent to it as a picture.
 */
object ArabicTextImage {
    private const val FONT = "flutter_assets/assets/fonts/ScheherazadeNew-Regular.ttf"
    private const val MAX_SP = 30
    private const val MIN_SP = 15

    /** The text as large as fits in [width] by [height] dp. */
    fun draw(context: Context, text: String, width: Int, height: Int): Bitmap {
        val metrics = context.resources.displayMetrics
        val w = (width.coerceAtLeast(80) * metrics.density).toInt()
        val h = (height.coerceAtLeast(28) * metrics.density).toInt()
        val paint = TextPaint(TextPaint.ANTI_ALIAS_FLAG).apply {
            color = Color.WHITE
            typeface = runCatching { Typeface.createFromAsset(context.assets, FONT) }
                .getOrDefault(Typeface.DEFAULT)
        }
        fun layout(sp: Int, lines: Int = Int.MAX_VALUE): StaticLayout {
            paint.textSize = sp * metrics.scaledDensity
            return build(text, paint, w, lines)
        }
        val fitting = (MAX_SP downTo MIN_SP).firstNotNullOfOrNull { sp ->
            layout(sp).takeIf { it.height <= h }
        }
        val layout = fitting ?: run {
            val whole = layout(MIN_SP)
            val lines = (0 until whole.lineCount).count { whole.getLineBottom(it) <= h }
            layout(MIN_SP, lines.coerceAtLeast(1))
        }
        return Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888).also {
            val canvas = Canvas(it)
            canvas.translate(0f, ((h - layout.height) / 2f).coerceAtLeast(0f))
            layout.draw(canvas)
        }
    }

    private fun build(text: String, paint: TextPaint, width: Int, lines: Int) =
        StaticLayout.Builder.obtain(text, 0, text.length, paint, width)
            .setAlignment(Layout.Alignment.ALIGN_NORMAL)
            .setLineSpacing(0f, 0.86f)
            .setIncludePad(true)
            .setMaxLines(lines)
            .setEllipsize(TextUtils.TruncateAt.END)
            .apply {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                    setUseLineSpacingFromFallbacks(true)
                }
            }
            .build()
}
