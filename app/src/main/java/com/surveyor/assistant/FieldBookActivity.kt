package com.surveyor.assistant

import android.app.Activity
import android.os.Bundle
import android.view.Gravity
import android.view.View
import android.widget.*
import android.graphics.Color
import com.surveyor.assistant.data.SurveyDatabase

class FieldBookActivity : Activity() {
    private lateinit var db: SurveyDatabase
    private lateinit var list: LinearLayout
    private var projectId: Long = -1L
    private val dark = Color.rgb(16, 42, 39)
    private val green = Color.rgb(20, 125, 100)
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        db = SurveyDatabase(this)
        projectId = getSharedPreferences("survey_session", MODE_PRIVATE).getLong("active_project_id", -1L)
        val project = db.project(projectId)
        val root = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL; setPadding(18, 18, 18, 18); setBackgroundColor(Color.rgb(244,247,246)); layoutDirection = View.LAYOUT_DIRECTION_RTL }
        root.addView(TextView(this).apply { text = "دفتر الحقل"; textSize = 23f; setTextColor(dark); gravity = Gravity.RIGHT })
        if (project == null) {
            root.addView(TextView(this).apply { text = "لا يوجد مشروع نشط. أنشئ مشروعاً أولاً."; textSize = 15f; setTextColor(Color.DKGRAY) })
            root.addView(Button(this).apply { text = "العودة للمشاريع"; isAllCaps = false; setOnClickListener { finish() } })
            setContentView(root); return
        }
        root.addView(TextView(this).apply { text = "المشروع: " + project.name + " • " + project.coordinateSystem; textSize = 13f; setTextColor(green) })
        val number = EditText(this).apply { hint = "رقم النقطة (إلزامي)" }
        val code = EditText(this).apply { hint = "كود النقطة" }
        val east = EditText(this).apply { hint = "Easting"; inputType = 12290 }
        val north = EditText(this).apply { hint = "Northing"; inputType = 8194 }
        val rl = EditText(this).apply { hint = "RL / المنسوب (اختياري)"; inputType = 8194 }
        val desc = EditText(this).apply { hint = "الوصف والملاحظات" }
        listOf(number, code, east, north, rl, desc).forEach { root.addView(it) }
        root.addView(Button(this).apply {
            text = "حفظ النقطة"; isAllCaps = false
            setOnClickListener {
                try {
                    val no = number.text.toString().trim()
                    val e = east.text.toString().trim().toDouble()
                    val n = north.text.toString().trim().toDouble()
                    val z = rl.text.toString().trim().takeIf { it.isNotEmpty() }?.toDouble()
                    db.addPoint(projectId, no, code.text.toString(), e, n, z, desc.text.toString())
                    Toast.makeText(this@FieldBookActivity, "تم حفظ النقطة " + no, Toast.LENGTH_SHORT).show()
                    number.setText(""); code.setText(""); east.setText(""); north.setText(""); rl.setText(""); desc.setText("")
                    render()
                } catch (e: android.database.sqlite.SQLiteConstraintException) {
                    Toast.makeText(this@FieldBookActivity, "رقم النقطة مستخدم مسبقاً في هذا المشروع", Toast.LENGTH_LONG).show()
                } catch (e: Exception) {
                    Toast.makeText(this@FieldBookActivity, "تحقق من البيانات: " + (e.message ?: ""), Toast.LENGTH_LONG).show()
                }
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
        val points = db.points(projectId)
        list.addView(TextView(this).apply { text = "النقاط المسجلة: " + points.size; textSize = 17f; setTextColor(dark) })
        points.forEach { p ->
            list.addView(LinearLayout(this).apply {
                orientation = LinearLayout.VERTICAL; setPadding(12, 10, 12, 10); setBackgroundColor(Color.WHITE)
                addView(TextView(this@FieldBookActivity).apply { text = p.pointNumber + "  " + p.code; textSize = 16f; setTextColor(green) })
                addView(TextView(this@FieldBookActivity).apply { text = "E = " + p.easting + "    N = " + p.northing; textSize = 13f; setTextColor(dark) })
                addView(TextView(this@FieldBookActivity).apply { text = "RL = " + (p.elevation?.toString() ?: "—") + "    " + p.description; textSize = 12f; setTextColor(Color.DKGRAY) })
            }, LinearLayout.LayoutParams(-1, -2).apply { bottomMargin = 8 })
        }
    }
}
