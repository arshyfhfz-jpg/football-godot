package com.surveyor.assistant.domain

/**
 * Raw staff observation. Readings are metres and are never overwritten by computed RLs.
 * BS starts a new instrument setup on a point with a known RL; IS/FS require an active HI.
 */
enum class StaffReadingType { BS, IS, FS }

data class StaffObservation(
    val pointName: String,
    val type: StaffReadingType,
    val reading: Double,
    val note: String = ""
)

data class ReducedLevel(
    val pointName: String,
    val type: StaffReadingType,
    val rawReading: Double,
    val heightOfInstrument: Double,
    val elevation: Double,
    val note: String
)

data class LevelBookResult(
    val rows: List<ReducedLevel>,
    val totalBacksights: Double,
    val totalForesights: Double,
    val startElevation: Double,
    val computedEndElevation: Double,
    /** ΣBS − ΣFS − (last RL − first RL); should be zero within rounding. */
    val arithmeticCheck: Double,
    val closingBenchmarkElevation: Double?,
    val closingError: Double?
)

object LevelBookCalculator {
    private const val EPS = 1e-8

    fun calculate(
        startPoint: String,
        startElevation: Double,
        observations: List<StaffObservation>,
        closingBenchmarkElevation: Double? = null
    ): LevelBookResult {
        require(startPoint.isNotBlank()) { "Starting benchmark name is required" }
        require(startElevation.isFinite()) { "Starting elevation must be finite" }
        require(observations.isNotEmpty()) { "At least one staff observation is required" }
        require(closingBenchmarkElevation == null || closingBenchmarkElevation.isFinite()) {
            "Closing benchmark elevation must be finite"
        }

        var currentPoint = startPoint.trim()
        var currentElevation = startElevation
        var hi: Double? = null
        var totalBs = 0.0
        var totalFs = 0.0
        val rows = mutableListOf<ReducedLevel>()

        observations.forEachIndexed { index, observation ->
            require(observation.pointName.isNotBlank()) { "Point name is required at row ${index + 1}" }
            require(observation.reading.isFinite() && observation.reading >= 0.0) {
                "Staff reading must be finite and non-negative at row ${index + 1}"
            }
            val point = observation.pointName.trim()
            when (observation.type) {
                StaffReadingType.BS -> {
                    require(hi == null) { "A new BS cannot start before the previous setup has an FS" }
                    hi = currentElevation + observation.reading
                    totalBs += observation.reading
                    rows += ReducedLevel(point, observation.type, observation.reading, hi!!, currentElevation, observation.note)
                    currentPoint = point
                }
                StaffReadingType.IS -> {
                    val activeHi = hi ?: error("IS requires a preceding BS at row ${index + 1}")
                    val rl = activeHi - observation.reading
                    rows += ReducedLevel(point, observation.type, observation.reading, activeHi, rl, observation.note)
                }
                StaffReadingType.FS -> {
                    val activeHi = hi ?: error("FS requires a preceding BS at row ${index + 1}")
                    val rl = activeHi - observation.reading
                    totalFs += observation.reading
                    rows += ReducedLevel(point, observation.type, observation.reading, activeHi, rl, observation.note)
                    currentPoint = point
                    currentElevation = rl
                    hi = null
                }
            }
        }
        require(hi == null) { "The final instrument setup must end with an FS" }
        val arithmetic = (totalBs - totalFs) - (currentElevation - startElevation)
        require(kotlin.math.abs(arithmetic) <= EPS) { "Level book arithmetic check failed" }
        val closingError = closingBenchmarkElevation?.let { currentElevation - it }
        return LevelBookResult(
            rows, totalBs, totalFs, startElevation, currentElevation,
            arithmetic, closingBenchmarkElevation, closingError
        )
    }
}
