package com.surveyor.assistant

import android.Manifest
import android.app.Activity
import android.content.pm.PackageManager
import android.location.Location
import android.location.LocationListener
import android.location.LocationManager
import android.os.Bundle
import android.view.Gravity
import android.view.View
import android.widget.*
import android.graphics.Color
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import kotlin.math.*

class MainActivity : Activity() {
    private lateinit var content: LinearLayout
    private lateinit var status: TextView
    private val green = Color.rgb(20, 125, 100)
    private val dark = Color.rgb(16, 42, 39)
    private val ink = Color.rgb(32, 48, 53)
    private val muted = Color.rgb(105, 122, 124)
    private val fields = mutableListOf<EditText>()
    private var locationManager: LocationManager? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        window.statusBarColor = dark
        window.navigationBarColor = dark
        window.decorView.layoutDirection = View.LAYOUT_DIRECTION_RTL
        val root = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setBackgroundColor(Color.rgb(244, 247, 246))
            layoutDirection = View.LAYOUT_DIRECTION_RTL
        }
        val header = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(22), dp(22), dp(22), dp(18))
            setBackgroundColor(dark)
        }
        header.addView(label("مساعد المسّاح", 25, Color.WHITE, true))
        header.addView(label("أدوات مساحية ميدانية • الإصدار 0.3", 13, Color.rgb(190, 218, 209), false))
        root.addView(header)
        val nav = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            setPadding(dp(8), dp(8), dp(8), dp(8))
            setBackgroundColor(Color.WHITE)
        }
        listOf("المشاريع", "دفتر الحقل", "المسافة", "المساحة", "المناسيب", "GPS").forEachIndexed { i, title ->
            nav.addView(Button(this).apply {
                text = title; textSize = 12f; isAllCaps = false; setTextColor(green)
                setOnClickListener {
                    when (i) {
                        0 -> startActivity(android.content.Intent(this@MainActivity, ProjectsActivity::class.java))
                        1 -> startActivity(android.content.Intent(this@MainActivity, FieldBookActivity::class.java))
                        else -> showTool(i - 2)
                    }
                }
            }, LinearLayout.LayoutParams(dp(104), dp(48)))
        }
        val navScroll = HorizontalScrollView(this).apply { isHorizontalScrollBarEnabled = false }
        navScroll.addView(nav)
        root.addView(navScroll)
        val scroll = ScrollView(this)
        content = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(16), dp(18), dp(16), dp(24))
        }
        scroll.addView(content)
        root.addView(scroll, LinearLayout.LayoutParams(-1, 0, 1f))
        status = label("الحسابات تعمل دون اتصال بالإنترنت.", 12, muted, false)
        status.setPadding(dp(16), dp(10), dp(16), dp(10))
        root.addView(status)
        setContentView(root)
        showTool(0)
    }

    private fun showTool(index: Int) {
        content.removeAllViews(); fields.clear()
        when (index) {
            0 -> {
                section("حساب المسافة والسمت", "أدخل إحداثيات النقطتين بالمتر.")
                field("E للنقطة A"); field("N للنقطة A")
                field("E للنقطة B"); field("N للنقطة B")
                action("احسب المسافة والسمت") {
                    val v = values(4) ?: return@action
                    val de = v[2] - v[0]; val dn = v[3] - v[1]
                    val dist = hypot(de, dn)
                    val az = (Math.toDegrees(atan2(de, dn)) + 360.0) % 360.0
                    result("المسافة الأفقية", "%.3f م".format(dist), "السمت من الشمال باتجاه عقارب الساعة", "%.4f°".format(az), "ΔE = %.3f م    ΔN = %.3f م".format(de, dn))
                }
            }
            1 -> {
                section("حساب مساحة مضلع", "أدخل كل نقطة في سطر مستقل بالترتيب: E,N. يلزم 3 نقاط على الأقل.")
                val input = EditText(this).apply {
                    minLines = 6; gravity = Gravity.TOP or Gravity.START; textSize = 15f
                    hint = "100.000,200.000\n130.000,205.000\n125.000,230.000"
                    setPadding(dp(14), dp(12), dp(14), dp(12))
                    background = rounded(Color.WHITE, Color.rgb(218, 228, 224))
                }
                content.addView(input, params(-1, -2, 0, 0, 0, 12))
                action("احسب المساحة والمحيط") {
                    try {
                        val pts = input.text.toString().lines().filter { it.isNotBlank() }.map {
                            val p = it.trim().split(Regex("[,;\\s]+"))
                            require(p.size >= 2); p[0].toDouble() to p[1].toDouble()
                        }
                        require(pts.size >= 3) { "أدخل ثلاث نقاط على الأقل" }
                        var twice = 0.0; var perimeter = 0.0
                        for (i in pts.indices) {
                            val a = pts[i]; val b = pts[(i + 1) % pts.size]
                            twice += a.first * b.second - b.first * a.second
                            perimeter += hypot(b.first - a.first, b.second - a.second)
                        }
                        result("المساحة الأفقية", "%.3f م²".format(abs(twice) / 2.0), "المحيط", "%.3f م".format(perimeter), "طريقة الإحداثيات (Shoelace)")
                    } catch (e: Exception) { toast("تحقق من الإحداثيات: ${e.message}") }
                }
            }
            2 -> {
                section("حساب المناسيب – طريقة HI", "أدخل منسوب النقطة المرجعية وقراءة خلفية ثم قراءة أمامية.")
                field("منسوب النقطة المرجعية RL (م)")
                field("القراءة الخلفية BS (م)")
                field("القراءة الأمامية FS (م)")
                action("احسب المنسوب الجديد") {
                    val v = values(3) ?: return@action
                    val hi = v[0] + v[1]; val rl = hi - v[2]
                    result("ارتفاع الجهاز HI", "%.4f م".format(hi), "منسوب النقطة الجديدة RL", "%.4f م".format(rl), "RL الجديد = RL المرجعي + BS − FS")
                }
            }
            else -> {
                section("موقع GPS من الهاتف", "يتطلب تفعيل خدمات الموقع ومنح الإذن. الدقة تعتمد على الهاتف والظروف المحيطة.")
                action("اقرأ موقعي الحالي") { readGps() }
                content.addView(label("GPS الهاتف للاستدلال العام وليس بديلاً عن GNSS مساحي أو الميزانية الدقيقة.", 13, muted, false))
            }
        }
    }
    private fun section(title: String, subtitle: String) {
        content.addView(label(title, 21, ink, true))
        content.addView(label(subtitle, 13, muted, false).apply { setPadding(0, dp(5), 0, dp(16)) })
    }
    private fun field(hintText: String): EditText {
        val e = EditText(this).apply {
            hint = hintText; textSize = 15f; isSingleLine = true
            inputType = android.text.InputType.TYPE_CLASS_NUMBER or android.text.InputType.TYPE_NUMBER_FLAG_DECIMAL or android.text.InputType.TYPE_NUMBER_FLAG_SIGNED
            setPadding(dp(14), dp(10), dp(14), dp(10))
            background = rounded(Color.WHITE, Color.rgb(218, 228, 224))
        }
        content.addView(e, params(-1, dp(54), 0, 0, 0, 9)); fields.add(e); return e
    }
    private fun values(count: Int): List<Double>? = try {
        require(fields.size >= count)
        fields.take(count).map { it.text.toString().trim().toDouble() }
    } catch (_: Exception) { toast("أكمل جميع الحقول بأرقام صحيحة"); null }

    private fun action(text: String, run: () -> Unit) {
        content.addView(Button(this).apply {
            this.text = text; isAllCaps = false; textSize = 15f
            setTextColor(Color.WHITE); background = rounded(green, green)
            setOnClickListener { run() }
        }, params(-1, dp(54), 0, 0, 0, 12))
    }
    private fun result(t1: String, v1: String, t2: String, v2: String, note: String) {
        val card = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL; setPadding(dp(18), dp(18), dp(18), dp(18))
            background = rounded(Color.WHITE, Color.rgb(225, 234, 230))
        }
        card.addView(label(t1, 13, muted, false))
        card.addView(label(v1, 25, green, true))
        card.addView(label(t2, 13, muted, false).apply { setPadding(0, dp(12), 0, 0) })
        card.addView(label(v2, 22, ink, true))
        card.addView(label(note, 12, muted, false).apply { setPadding(0, dp(10), 0, 0) })
        content.addView(card)
    }
    private fun readGps() {
        if (checkSelfPermission(Manifest.permission.ACCESS_FINE_LOCATION) != PackageManager.PERMISSION_GRANTED &&
            checkSelfPermission(Manifest.permission.ACCESS_COARSE_LOCATION) != PackageManager.PERMISSION_GRANTED) {
            requestPermissions(arrayOf(Manifest.permission.ACCESS_FINE_LOCATION, Manifest.permission.ACCESS_COARSE_LOCATION), 41)
            return
        }
        try {
            locationManager = getSystemService(LOCATION_SERVICE) as LocationManager
            val last = locationManager?.getLastKnownLocation(LocationManager.GPS_PROVIDER)
                ?: locationManager?.getLastKnownLocation(LocationManager.NETWORK_PROVIDER)
            if (last != null) showLocation(last)
            else {
                status.text = "جارٍ انتظار قراءة الموقع…"
                locationManager?.requestSingleUpdate(LocationManager.GPS_PROVIDER, object : LocationListener {
                    override fun onLocationChanged(location: Location) { showLocation(location) }
                    @Deprecated("Deprecated in Java") override fun onStatusChanged(provider: String?, s: Int, e: Bundle?) {}
                    override fun onProviderEnabled(provider: String) {}
                    override fun onProviderDisabled(provider: String) { toast("خدمة GPS غير مفعّلة") }
                }, mainLooper)
            }
        } catch (e: Exception) { toast("تعذر قراءة GPS: ${e.message}") }
    }
    private fun showLocation(l: Location) {
        content.addView(label("خط العرض: %.7f".format(l.latitude), 18, ink, true))
        content.addView(label("خط الطول: %.7f".format(l.longitude), 18, ink, true))
        content.addView(label("الدقة الأفقية: %.1f م".format(l.accuracy), 16, green, true))
        if (l.hasAltitude()) content.addView(label("الارتفاع المقدر: %.2f م".format(l.altitude), 16, ink, false))
        status.text = "آخر قراءة GPS: ${java.text.SimpleDateFormat("HH:mm:ss", java.util.Locale.getDefault()).format(java.util.Date(l.time))}"
    }
    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == 41 && grantResults.any { it == PackageManager.PERMISSION_GRANTED }) readGps()
        else if (requestCode == 41) toast("لم يتم منح إذن الموقع")
    }
    private fun label(s: String, size: Int, color: Int, bold: Boolean) = TextView(this).apply {
        text = s; textSize = size.toFloat(); setTextColor(color)
        if (bold) setTypeface(typeface, Typeface.BOLD)
        gravity = Gravity.RIGHT; layoutDirection = View.LAYOUT_DIRECTION_RTL
    }
    private fun rounded(color: Int, stroke: Int) = GradientDrawable().apply {
        setColor(color); cornerRadius = dp(14).toFloat(); setStroke(dp(1), stroke)
    }
    private fun params(w: Int, h: Int, l: Int, t: Int, r: Int, b: Int) = LinearLayout.LayoutParams(w, h).apply { setMargins(l, t, r, b) }
    private fun dp(v: Int) = (v * resources.displayMetrics.density).toInt()
    private fun toast(s: String) = Toast.makeText(this, s, Toast.LENGTH_LONG).show()
}
