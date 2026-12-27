package com.sdes.focus.sdes_companion

import org.junit.Assert.*
import org.junit.Test

class ShieldMessageTest {
    @Test fun promotesTheCurrentGoalWhenTheAttackFinishes() {
        val before = ShieldMessage.forAttack("Videos", "Python", false, false)
        assertEquals("Python", before.detail)
        val after = ShieldMessage.forAttack("Videos", "Python", false, true)
        assertEquals("Python", after.title)
        assertEquals(before.title, after.detail)
    }

    @Test fun permanentRestrictionsStillShowTheActiveSchedule() {
        val after = ShieldMessage.forAttack("Games", "Biology", true, true)
        assertEquals("Biology", after.title)
        assertTrue(after.detail.contains("always blocked"))
        assertEquals("Games can wait.", ShieldMessage.forAttack("Games", null, true, true).title)
    }
}
