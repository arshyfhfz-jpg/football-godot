package com.surveyor.assistant

import android.app.Activity
import android.os.Bundle
import android.view.Gravity
import android.view.View
import android.widget.*
import android.graphics.Color
import com.surveyor.assistant.data.SurveyDatabase

class ProjectsActivity : Activity() {
    private lateinit var db: SurveyDatabase
    private lateinit var list: LinearLayout
    private val green = Color.rgb(20, 125, 100)
    private val dark = Color.rgb(16, 42, 39)
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        db = SurveyDatabase(this)
        val root = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL; setPadding(20, 20, 20, 20); setBackgroundColor(Color.rgb(244,247,246)); layoutDirection = View.LAYOUT_DIRECTION_RTL }
        root.addView(TextView(this).apply { text = "المشاريع المساحية"; textSize = 23f; setTextColor(dark); gravity = Gravity.RIGHT })
        root.addView(TextView(this).apply { text = "أنشئ مشروعاً لكل موقع عمل، وحدد نظام الإحداثيات المستخدم."; textSize = 13f; setTextColor(Color.DKGRAY); gravity = Gravity.RIGHT })
        val name = EditText(this).apply { hint = "اسم المشروع"; textSize = 16f }
        val crs = EditText(this).apply { hint = "نظام الإحداثيات / Datum / Zone"; textSize = 15f }
        root.addView(name); root.addView(crs)
        root.addView(Button(this).apply {
            text = "إنشاء مشروع"; isAllCaps = false
            setOnClickListener {
                try {
                    val id = db.createProject(name.text.toString(), crs.text.toString())
                    getSharedPreferences("survey_session", MODE_PRIVATE).edit().putLong("active_project_id", id).apply()
                    name.setText(""); crs.setText(""); render()
                    Toast.makeText(this@ProjectsActivity, "تم إنشاء المشروع وتحديده كمشروع نشط", Toast.LENGTH_LONG).show()
                } catch (e: Exception) { Toast.makeText(this@ProjectsActivity, e.message ?: "تعذر إنشاء المشروع", Toast.LENGTH_LONG).show() }
            }
        })
        val scroll = ScrollView(this)
        list = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL; setPadding(0, 12, 0, 12) }
        scroll.addView(list); root.addView(scroll, LinearLayout.LayoutParams(-1, 0, 1f))
        root.addView(Button(this).apply { text = "العودة"; isAllCaps = false; setOnClickListener { finish() } })
        setContentView(root); render()
    }
    private fun render() {
        list.removeAllViews()
        val active = getSharedPreferences("survey_session", MODE_PRIVATE).getLong("active_project_id", -1L)
        val projects = db.projects()
        if (projects.isEmpty()) list.addView(TextView(this).apply { text = "لا توجد مشاريع محفوظة بعد."; textSize = 14f; setTextColor(Color.DKGRAY) })
        projects.forEach { p ->
            val count = db.pointCount(p.id)
            list.addView(LinearLayout(this).apply {
                orientation = LinearLayout.VERTICAL; setPadding(14, 12, 14, 12); setBackgroundColor(Color.WHITE)
                addView(TextView(this@ProjectsActivity).apply { text = p.name; textSize = 18f; setTextColor(dark) })
                addView(TextView(this@ProjectsActivity).apply { text = p.coordinateSystem + " • " + count + " نقطة"; textSize = 13f; setTextColor(Color.DKGRAY) })
                addView(Button(this@ProjectsActivity).apply {
                    text = if (p.id == active) "المشروع النشط — فتح دفتر الحقل" else "اختيار المشروع وفتح دفتر الحقل"
                    isAllCaps = false
                    setOnClickListener {
                        getSharedPreferences("survey_session", MODE_PRIVATE).edit().putLong("active_project_id", p.id).apply()
                        startActivity(android.content.Intent(this@ProjectsActivity, FieldBookActivity::class.java))
                    }
                })
            }, LinearLayout.LayoutParams(-1, -2).apply { bottomMargin = 10 })
        }
    }
}
