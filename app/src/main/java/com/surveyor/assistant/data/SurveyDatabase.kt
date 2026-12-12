package com.surveyor.assistant.data

import android.content.ContentValues
import android.content.Context
import android.database.sqlite.SQLiteDatabase
import android.database.sqlite.SQLiteOpenHelper

data class SurveyProject(val id: Long, val name: String, val coordinateSystem: String, val createdAt: Long)
data class SurveyPoint(
    val id: Long, val projectId: Long, val pointNumber: String, val code: String,
    val easting: Double, val northing: Double, val elevation: Double?,
    val description: String, val createdAt: Long
)

class SurveyDatabase(context: Context) : SQLiteOpenHelper(context, "surveyor_assistant.db", null, 1) {
    override fun onCreate(db: SQLiteDatabase) {
        db.execSQL("CREATE TABLE projects (id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL, coordinate_system TEXT NOT NULL DEFAULT 'غير محدد', created_at INTEGER NOT NULL)")
        db.execSQL("CREATE TABLE survey_points (id INTEGER PRIMARY KEY AUTOINCREMENT, project_id INTEGER NOT NULL, point_number TEXT NOT NULL, code TEXT NOT NULL DEFAULT '', easting REAL NOT NULL, northing REAL NOT NULL, elevation REAL, description TEXT NOT NULL DEFAULT '', created_at INTEGER NOT NULL, FOREIGN KEY(project_id) REFERENCES projects(id) ON DELETE CASCADE, UNIQUE(project_id, point_number))")
        db.execSQL("CREATE INDEX idx_points_project ON survey_points(project_id, id DESC)")
    }
    override fun onUpgrade(db: SQLiteDatabase, oldVersion: Int, newVersion: Int) {
        // Add explicit, non-destructive migrations when the schema version changes.
    }
    fun createProject(name: String, crs: String): Long {
        require(name.isNotBlank()) { "اسم المشروع مطلوب" }
        val v = ContentValues().apply {
            put("name", name.trim())
            put("coordinate_system", crs.trim().ifBlank { "غير محدد" })
            put("created_at", System.currentTimeMillis())
        }
        return writableDatabase.insertOrThrow("projects", null, v)
    }
    fun projects(): List<SurveyProject> {
        val out = mutableListOf<SurveyProject>()
        readableDatabase.query("projects", null, null, null, null, null, "created_at DESC").use { c ->
            while (c.moveToNext()) out += SurveyProject(
                c.getLong(c.getColumnIndexOrThrow("id")),
                c.getString(c.getColumnIndexOrThrow("name")),
                c.getString(c.getColumnIndexOrThrow("coordinate_system")),
                c.getLong(c.getColumnIndexOrThrow("created_at"))
            )
        }
        return out
    }
    fun project(id: Long): SurveyProject? = readableDatabase.query("projects", null, "id=?", arrayOf(id.toString()), null, null, null).use { c ->
        if (!c.moveToFirst()) null else SurveyProject(
            c.getLong(c.getColumnIndexOrThrow("id")),
            c.getString(c.getColumnIndexOrThrow("name")),
            c.getString(c.getColumnIndexOrThrow("coordinate_system")),
            c.getLong(c.getColumnIndexOrThrow("created_at"))
        )
    }
    fun addPoint(projectId: Long, number: String, code: String, e: Double, n: Double, rl: Double?, description: String): Long {
        require(number.isNotBlank()) { "رقم النقطة مطلوب" }
        require(e.isFinite() && n.isFinite()) { "الإحداثيات غير صالحة" }
        require(rl == null || rl.isFinite()) { "المنسوب غير صالح" }
        val v = ContentValues().apply {
            put("project_id", projectId); put("point_number", number.trim()); put("code", code.trim())
            put("easting", e); put("northing", n)
            if (rl == null) putNull("elevation") else put("elevation", rl)
            put("description", description.trim()); put("created_at", System.currentTimeMillis())
        }
        return writableDatabase.insertOrThrow("survey_points", null, v)
    }
    fun points(projectId: Long): List<SurveyPoint> {
        val out = mutableListOf<SurveyPoint>()
        readableDatabase.query("survey_points", null, "project_id=?", arrayOf(projectId.toString()), null, null, "id DESC").use { c ->
            while (c.moveToNext()) {
                val z = c.getColumnIndexOrThrow("elevation")
                out += SurveyPoint(
                    c.getLong(c.getColumnIndexOrThrow("id")), c.getLong(c.getColumnIndexOrThrow("project_id")),
                    c.getString(c.getColumnIndexOrThrow("point_number")), c.getString(c.getColumnIndexOrThrow("code")),
                    c.getDouble(c.getColumnIndexOrThrow("easting")), c.getDouble(c.getColumnIndexOrThrow("northing")),
                    if (c.isNull(z)) null else c.getDouble(z),
                    c.getString(c.getColumnIndexOrThrow("description")), c.getLong(c.getColumnIndexOrThrow("created_at"))
                )
            }
        }
        return out
    }
    fun pointCount(projectId: Long): Int = readableDatabase.rawQuery(
        "SELECT COUNT(*) FROM survey_points WHERE project_id=?", arrayOf(projectId.toString())
    ).use { if (it.moveToFirst()) it.getInt(0) else 0 }
}
