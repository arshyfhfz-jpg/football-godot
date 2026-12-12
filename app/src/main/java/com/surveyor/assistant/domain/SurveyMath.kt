package com.surveyor.assistant.domain

import kotlin.math.abs
import kotlin.math.atan2
import kotlin.math.hypot

data class Coordinate(
    val easting: Double,
    val northing: Double
)

data class InverseResult(
    val distance: Double,
    /** Grid azimuth measured clockwise from north, in decimal degrees [0, 360). */
    val azimuthDegrees: Double,
    val deltaEasting: Double,
    val deltaNorthing: Double
)

data class PolygonResult(
    val area: Double,
    val perimeter: Double,
    val signedArea: Double,
    val vertexCount: Int
)

data class LevelResult(
    val heightOfInstrument: Double,
    val foresightElevation: Double
)

data class TraverseLeg(
    val length: Double,
    val deltaEasting: Double,
    val deltaNorthing: Double
)

data class AdjustedTraverseLeg(
    val original: TraverseLeg,
    val correctionEasting: Double,
    val correctionNorthing: Double,
    val adjustedDeltaEasting: Double,
    val adjustedDeltaNorthing: Double
)

data class BowditchResult(
    val closureEasting: Double,
    val closureNorthing: Double,
    val linearMisclosure: Double,
    val perimeter: Double,
    val relativePrecision: Double,
    val legs: List<AdjustedTraverseLeg>
)

/**
 * Pure, unit-testable survey calculations.
 *
 * All coordinates and lengths must use one consistent linear unit.
 * Azimuths are grid azimuths, clockwise from north; no grid-to-ground
 * or convergence correction is applied here.
 */
object SurveyMath {
    private const val EPSILON = 1e-9

    fun inverse(from: Coordinate, to: Coordinate): InverseResult {
        validate(from.easting, from.northing, to.easting, to.northing)
        val de = to.easting - from.easting
        val dn = to.northing - from.northing
        val distance = hypot(de, dn)
        val azimuth = if (distance <= EPSILON) 0.0 else normalizeAzimuth(Math.toDegrees(atan2(de, dn)))
        return InverseResult(distance, azimuth, de, dn)
    }

    fun direct(start: Coordinate, distance: Double, azimuthDegrees: Double): Coordinate {
        validate(start.easting, start.northing, distance, azimuthDegrees)
        require(distance >= 0.0) { "Distance must not be negative" }
        val radians = Math.toRadians(normalizeAzimuth(azimuthDegrees))
        return Coordinate(
            start.easting + distance * kotlin.math.sin(radians),
            start.northing + distance * kotlin.math.cos(radians)
        )
    }

    fun polygon(input: List<Coordinate>): PolygonResult {
        require(input.size >= 3) { "At least three vertices are required" }
        input.forEach { validate(it.easting, it.northing) }

        val points = if (input.size > 3 && input.first() == input.last()) input.dropLast(1) else input
        require(points.size >= 3) { "At least three distinct vertices are required" }
        require(points.distinct().size == points.size) { "Duplicate polygon vertices are not allowed" }
        require(!hasSelfIntersection(points)) { "Polygon edges must not intersect" }

        var twiceArea = 0.0
        var perimeter = 0.0
        for (i in points.indices) {
            val a = points[i]
            val b = points[(i + 1) % points.size]
            twiceArea += a.easting * b.northing - b.easting * a.northing
            perimeter += hypot(b.easting - a.easting, b.northing - a.northing)
        }
        val signedArea = twiceArea / 2.0
        require(abs(signedArea) > EPSILON) { "Polygon area is zero" }
        return PolygonResult(abs(signedArea), perimeter, signedArea, points.size)
    }

    fun heightOfInstrument(knownElevation: Double, backsight: Double, foresight: Double): LevelResult {
        validate(knownElevation, backsight, foresight)
        require(backsight >= 0.0 && foresight >= 0.0) { "Staff readings must not be negative" }
        val hi = knownElevation + backsight
        return LevelResult(hi, hi - foresight)
    }

    /** Positive value means the observed arithmetic check is high by that amount. */
    fun levelingMisclosure(
        totalBacksights: Double,
        totalForesights: Double,
        startElevation: Double,
        endElevation: Double
    ): Double {
        validate(totalBacksights, totalForesights, startElevation, endElevation)
        return (totalBacksights - totalForesights) - (endElevation - startElevation)
    }

    /**
     * Bowditch (compass) adjustment. Each coordinate correction is proportional
     * to the leg length. The supplied leg lengths must be horizontal lengths
     * in the same unit as the coordinate differences.
     */
    fun bowditch(legs: List<TraverseLeg>): BowditchResult {
        require(legs.size >= 2) { "At least two traverse legs are required" }
        legs.forEach {
            validate(it.length, it.deltaEasting, it.deltaNorthing)
            require(it.length > 0.0) { "Traverse leg lengths must be positive" }
        }
        val perimeter = legs.sumOf { it.length }
        require(perimeter > EPSILON) { "Traverse perimeter must be positive" }
        val closureE = legs.sumOf { it.deltaEasting }
        val closureN = legs.sumOf { it.deltaNorthing }
        val misclosure = hypot(closureE, closureN)

        val adjusted = legs.map { leg ->
            val correctionE = -closureE * leg.length / perimeter
            val correctionN = -closureN * leg.length / perimeter
            AdjustedTraverseLeg(
                leg,
                correctionE,
                correctionN,
                leg.deltaEasting + correctionE,
                leg.deltaNorthing + correctionN
            )
        }
        return BowditchResult(
            closureE,
            closureN,
            misclosure,
            perimeter,
            if (misclosure <= EPSILON) Double.POSITIVE_INFINITY else perimeter / misclosure,
            adjusted
        )
    }

    private fun normalizeAzimuth(value: Double): Double {
        val normalized = ((value % 360.0) + 360.0) % 360.0
        return if (abs(normalized - 360.0) <= EPSILON) 0.0 else normalized
    }

    private fun validate(vararg values: Double) {
        require(values.all { it.isFinite() }) { "All numeric inputs must be finite" }
    }

    private fun hasSelfIntersection(points: List<Coordinate>): Boolean {
        val n = points.size
        for (i in 0 until n) {
            val a1 = points[i]
            val a2 = points[(i + 1) % n]
            for (j in i + 1 until n) {
                if (j == i || j == (i + 1) % n || (j + 1) % n == i) continue
                val b1 = points[j]
                val b2 = points[(j + 1) % n]
                if (segmentsIntersect(a1, a2, b1, b2)) return true
            }
        }
        return false
    }

    private fun segmentsIntersect(a: Coordinate, b: Coordinate, c: Coordinate, d: Coordinate): Boolean {
        fun cross(p: Coordinate, q: Coordinate, r: Coordinate): Double =
            (q.easting - p.easting) * (r.northing - p.northing) -
                (q.northing - p.northing) * (r.easting - p.easting)

        fun onSegment(p: Coordinate, q: Coordinate, r: Coordinate): Boolean =
            q.easting >= minOf(p.easting, r.easting) - EPSILON &&
                q.easting <= maxOf(p.easting, r.easting) + EPSILON &&
                q.northing >= minOf(p.northing, r.northing) - EPSILON &&
                q.northing <= maxOf(p.northing, r.northing) + EPSILON

        val o1 = cross(a, b, c)
        val o2 = cross(a, b, d)
        val o3 = cross(c, d, a)
        val o4 = cross(c, d, b)
        if (((o1 > EPSILON && o2 < -EPSILON) || (o1 < -EPSILON && o2 > EPSILON)) &&
            ((o3 > EPSILON && o4 < -EPSILON) || (o3 < -EPSILON && o4 > EPSILON))) return true
        return (abs(o1) <= EPSILON && onSegment(a, c, b)) ||
            (abs(o2) <= EPSILON && onSegment(a, d, b)) ||
            (abs(o3) <= EPSILON && onSegment(c, a, d)) ||
            (abs(o4) <= EPSILON && onSegment(c, b, d))
    }
}
