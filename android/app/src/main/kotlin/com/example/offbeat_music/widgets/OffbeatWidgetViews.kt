package com.example.offbeat_music.widgets

import android.app.PendingIntent
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.BitmapShader
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.RectF
import android.graphics.Shader
import android.net.Uri
import android.view.View
import android.widget.RemoteViews
import com.example.offbeat_music.MainActivity
import com.example.offbeat_music.R
import kotlin.math.roundToInt

/**
 * Builds the three widgets' views from a [WidgetState] (WI-050, S-71;
 * layouts in res/layout/widget_*.xml).
 *
 * - The card opens Now Playing (offbeat://now-playing, WI-027 / BUG-004).
 * - Play / pause, next and previous go to [WidgetActionReceiver], which
 *   hands them to audio_service's media session while the app runs; when it
 *   does not ([WidgetState.live] false) they open Now Playing too.
 * - Artwork: the app's square thumbnails, scaled to the size drawn at this
 *   screen's density and rounded as drawn (the launcher cannot open the
 *   app's files, so it gets bitmaps).
 */
internal object OffbeatWidgetViews {
    fun small(context: Context, state: WidgetState): RemoteViews =
        RemoteViews(context.packageName, R.layout.widget_small).apply {
            common(context, state, artSizeDp = 64f, artRadiusDp = 6f)
        }

    fun wide(context: Context, state: WidgetState): RemoteViews =
        RemoteViews(context.packageName, R.layout.widget_wide).apply {
            common(context, state, artSizeDp = 142f, artRadiusDp = 10f)
            setImageViewBitmap(R.id.widget_progress, progressBar(state))
            control(context, state, R.id.widget_previous, WidgetActionReceiver.PREVIOUS)
            control(context, state, R.id.widget_next, WidgetActionReceiver.NEXT)
        }

    fun large(context: Context, state: WidgetState): RemoteViews =
        RemoteViews(context.packageName, R.layout.widget_large).apply {
            common(context, state, artSizeDp = 64f, artRadiusDp = 6f)
            control(context, state, R.id.widget_next, WidgetActionReceiver.NEXT)
            val any = if (state.upNext.isEmpty()) View.GONE else View.VISIBLE
            setViewVisibility(R.id.widget_divider, any)
            setViewVisibility(R.id.widget_up_next_label, any)
            UP_NEXT_ROWS.forEachIndexed { index, ids ->
                val song = state.upNext.getOrNull(index)
                setViewVisibility(ids.row, if (song == null) View.GONE else View.VISIBLE)
                if (song != null) {
                    setTextViewText(ids.title, song.title)
                    setTextViewText(ids.artist, song.artist)
                    setViewVisibility(ids.artist, if (song.artist.isEmpty()) View.GONE else View.VISIBLE)
                    artwork(context, ids.art, song.artwork, 36f, 6f)
                }
            }
        }

    /** The card, the song, its artwork and the play / pause disc. */
    private fun RemoteViews.common(
        context: Context,
        state: WidgetState,
        artSizeDp: Float,
        artRadiusDp: Float,
    ) {
        val song = state.song
        setOnClickPendingIntent(R.id.widget_root, openNowPlaying(context))
        setContentDescription(
            R.id.widget_root,
            when {
                song == null -> context.getString(R.string.widget_open_nothing)
                song.artist.isEmpty() -> context.getString(R.string.widget_open_title, song.title)
                else -> context.getString(R.string.widget_open_song, song.title, song.artist)
            },
        )
        setTextViewText(
            R.id.widget_title,
            song?.title ?: context.getString(R.string.widget_nothing_playing),
        )
        val artist = song?.artist.orEmpty()
        setTextViewText(R.id.widget_artist, artist)
        setViewVisibility(R.id.widget_artist, if (artist.isEmpty()) View.GONE else View.VISIBLE)
        artwork(context, R.id.widget_art, song?.artwork.orEmpty(), artSizeDp, artRadiusDp)

        setInt(R.id.widget_play_pause_disc, "setColorFilter", state.accent)
        setInt(R.id.widget_play_pause_icon, "setColorFilter", state.onAccent)
        setImageViewResource(
            R.id.widget_play_pause_icon,
            if (state.playing) R.drawable.widget_ic_pause else R.drawable.widget_ic_play,
        )
        setContentDescription(
            R.id.widget_play_pause,
            context.getString(if (state.playing) R.string.widget_pause else R.string.widget_play),
        )
        control(context, state, R.id.widget_play_pause, WidgetActionReceiver.PLAY_PAUSE)
    }

    /** A transport button: to the media session while the app runs, else Now Playing. */
    private fun RemoteViews.control(context: Context, state: WidgetState, id: Int, action: String) {
        setOnClickPendingIntent(
            id,
            if (state.live) WidgetActionReceiver.pendingIntent(context, action) else openNowPlaying(context),
        )
    }

    /** The song's artwork, or the empty sleeve (surface-3). */
    private fun RemoteViews.artwork(
        context: Context,
        id: Int,
        path: String,
        sizeDp: Float,
        radiusDp: Float,
    ) {
        val density = context.resources.displayMetrics.density
        val bitmap = if (path.isEmpty()) null else roundedSquare(path, (sizeDp * density).roundToInt(), radiusDp / sizeDp)
        if (bitmap == null) {
            setImageViewResource(id, R.drawable.widget_sleeve_empty)
        } else {
            setImageViewBitmap(id, bitmap)
        }
    }

    /** The bar's bitmap: the played thousandths in the accent, the rest surface-3. */
    private fun progressBar(state: WidgetState): Bitmap {
        val bitmap = Bitmap.createBitmap(PROGRESS_STEPS, 1, Bitmap.Config.ARGB_8888)
        val played = state.progress.coerceIn(0, PROGRESS_STEPS)
        val pixels = IntArray(PROGRESS_STEPS) { if (it < played) state.accent else SURFACE_3 }
        bitmap.setPixels(pixels, 0, PROGRESS_STEPS, 0, 0, PROGRESS_STEPS, 1)
        return bitmap
    }

    /**
     * The square image at [path] scaled to [size] px with corners of
     * [radiusShare] of a side; null when it cannot be read.
     */
    private fun roundedSquare(path: String, size: Int, radiusShare: Float): Bitmap? {
        val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeFile(path, bounds)
        if (bounds.outWidth <= 0 || bounds.outHeight <= 0) return null
        var sample = 1
        while (minOf(bounds.outWidth, bounds.outHeight) / (sample * 2) >= size) sample *= 2
        val source = BitmapFactory.decodeFile(path, BitmapFactory.Options().apply { inSampleSize = sample })
            ?: return null
        val side = minOf(size, minOf(source.width, source.height))
        val out = Bitmap.createBitmap(side, side, Bitmap.Config.ARGB_8888)
        val scale = side.toFloat() / minOf(source.width, source.height)
        val shader = BitmapShader(source, Shader.TileMode.CLAMP, Shader.TileMode.CLAMP).apply {
            setLocalMatrix(
                android.graphics.Matrix().apply {
                    setScale(scale, scale)
                    postTranslate(
                        (side - source.width * scale) / 2f,
                        (side - source.height * scale) / 2f,
                    )
                },
            )
        }
        val paint = Paint(Paint.ANTI_ALIAS_FLAG or Paint.FILTER_BITMAP_FLAG).apply { this.shader = shader }
        val radius = side * radiusShare
        Canvas(out).drawRoundRect(RectF(0f, 0f, side.toFloat(), side.toFloat()), radius, radius, paint)
        source.recycle()
        return out
    }

    /** Opens Now Playing in the app (MainActivity follows the link, BUG-004). */
    fun openNowPlaying(context: Context): PendingIntent {
        val intent = Intent(Intent.ACTION_VIEW, Uri.parse(NOW_PLAYING_LINK))
            .setComponent(ComponentName(context, MainActivity::class.java))
        return PendingIntent.getActivity(
            context,
            0,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }

    private class UpNextIds(val row: Int, val art: Int, val title: Int, val artist: Int)

    private val UP_NEXT_ROWS = listOf(
        UpNextIds(R.id.widget_up_next_0, R.id.widget_up_next_art_0, R.id.widget_up_next_title_0, R.id.widget_up_next_artist_0),
        UpNextIds(R.id.widget_up_next_1, R.id.widget_up_next_art_1, R.id.widget_up_next_title_1, R.id.widget_up_next_artist_1),
        UpNextIds(R.id.widget_up_next_2, R.id.widget_up_next_art_2, R.id.widget_up_next_title_2, R.id.widget_up_next_artist_2),
    )

    // Now Playing's link (lib/app/routes/deep_links.dart).
    private const val NOW_PLAYING_LINK = "offbeat://now-playing"

    private const val PROGRESS_STEPS = 1000

    // surface-3 (res/values/colors.xml offbeat_surface3).
    private val SURFACE_3 = Color.parseColor("#35302B")
}
