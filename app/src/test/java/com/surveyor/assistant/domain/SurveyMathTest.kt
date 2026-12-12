package com.surveyor.assistant.domain

import org.junit.Assert.assertEquals
import org.junit.Assert.assertThrows
import org.junit.Test
import kotlin.math.abs

class SurveyMathTest {
    @Test fun inverseUsesClockwiseAzimuthFromNorth() {
        val result = SurveyMath.inverse(Coordinate(500.0, 1000.0), Coordinate(530.0, 1040.0))
        assertEquals(50.0, result.distance, 1e-9)
        assertEquals(36.8698976458, result.azimuthDegrees, 1e-8)
    }

    @Test fun directAndInverseAreConsistent() {
        val start = Coordinate(250.0, 750.0)
        val end = SurveyMath.direct(start, 125.0, 135.0)
        val inverse = SurveyMath.inverse(start, end)
        assertEquals(125.0, inverse.distance, 1e-8)
        assertEquals(135.0, inverse.azimuthDegrees, 1e-8)
    }

    @Test fun squareAreaAndPerimeterAreCorrect() {
        val result = SurveyMath.polygon(listOf(
            Coordinate(0.0, 0.0), Coordinate(10.0, 0.0),
            Coordinate(10.0, 10.0), Coordinate(0.0, 10.0)
        ))
        assertEquals(100.0, result.area, 1e-9)
        assertEquals(40.0, result.perimeter, 1e-9)
        assertEquals(4, result.vertexCount)
    }

    @Test fun polygonRejectsSelfIntersection() {
        assertThrows(IllegalArgumentException::class.java) {
            SurveyMath.polygon(listOf(
                Coordinate(0.0, 0.0), Coordinate(10.0, 10.0),
                Coordinate(0.0, 10.0), Coordinate(10.0, 0.0)
            ))
        }
    }

    @Test fun heightOfInstrumentComputesNewElevation() {
        val result = SurveyMath.heightOfInstrument(100.0, 1.25, 0.85)
        assertEquals(101.25, result.heightOfInstrument, 1e-9)
        assertEquals(100.40, result.foresightElevation, 1e-9)
    }

    @Test fun bowditchCorrectionsCloseTraverse() {
        val result = SurveyMath.bowditch(listOf(
            TraverseLeg(100.0, 100.0, 0.0),
            TraverseLeg(100.0, 0.0, 99.0),
            TraverseLeg(100.0, -99.0, 0.0),
            TraverseLeg(100.0, 0.0, -100.0)
        ))
        assertEquals(1.0, result.closureEasting, 1e-9)
        assertEquals(-1.0, result.closureNorthing, 1e-9)
        assertEquals(0.0, result.legs.sumOf { it.adjustedDeltaEasting }, 1e-9)
        assertEquals(0.0, result.legs.sumOf { it.adjustedDeltaNorthing }, 1e-9)
        assert(abs(result.relativePrecision - 282.8427124746) < 1e-6)
    }
}
