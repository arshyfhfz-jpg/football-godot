package com.surveyor.assistant.domain

import org.junit.Assert.assertEquals
import org.junit.Assert.assertThrows
import org.junit.Test

class LevelBookCalculatorTest {
    @Test fun calculatesHiIsAndFsAcrossTwoSetups() {
        val result = LevelBookCalculator.calculate(
            "BM1", 100.0,
            listOf(
                StaffObservation("BM1", StaffReadingType.BS, 1.5),
                StaffObservation("P1", StaffReadingType.IS, 1.2),
                StaffObservation("CP1", StaffReadingType.FS, 2.0),
                StaffObservation("CP1", StaffReadingType.BS, 0.8),
                StaffObservation("P2", StaffReadingType.IS, 1.1),
                StaffObservation("BM2", StaffReadingType.FS, 1.3)
            ),
            closingBenchmarkElevation = 98.0
        )
        assertEquals(101.5, result.rows[0].heightOfInstrument, 1e-9)
        assertEquals(100.3, result.rows[1].elevation, 1e-9)
        assertEquals(99.5, result.rows[2].elevation, 1e-9)
        assertEquals(99.2, result.rows[4].elevation, 1e-9)
        assertEquals(99.0, result.computedEndElevation, 1e-9)
        assertEquals(1.0, result.closingError!!, 1e-9)
        assertEquals(0.0, result.arithmeticCheck, 1e-9)
    }

    @Test fun rejectsIsWithoutBacksight() {
        assertThrows(IllegalStateException::class.java) {
            LevelBookCalculator.calculate("BM", 50.0,
                listOf(StaffObservation("P1", StaffReadingType.IS, 1.0)))
        }
    }

    @Test fun rejectsSetupWithoutForesight() {
        assertThrows(IllegalArgumentException::class.java) {
            LevelBookCalculator.calculate("BM", 50.0,
                listOf(StaffObservation("BM", StaffReadingType.BS, 1.0)))
        }
    }

    @Test fun rejectsNegativeStaffReading() {
        assertThrows(IllegalArgumentException::class.java) {
            LevelBookCalculator.calculate("BM", 50.0,
                listOf(StaffObservation("BM", StaffReadingType.BS, -0.5)))
        }
    }
}
