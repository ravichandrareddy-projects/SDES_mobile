package com.sdes.focus.sdes_companion

import org.junit.Assert.*
import org.junit.Test

class FocusPlanTest {
    private val first = FocusWindow("a","Read",100,200,setOf("video"),false,emptySet())
    private val second = FocusWindow("b","Write",200,300,emptySet(),true,setOf("notes"))
    private val plan = FocusPlan(listOf(first,second),setOf("always"))

    @Test fun boundariesAreExclusiveAndBackToBack() {
        assertNull(plan.active(99))
        assertEquals(100L, plan.next(99))
        assertEquals(first, plan.active(100))
        assertEquals(200L, plan.next(100))
        assertEquals(second, plan.active(200))
        assertNull(plan.active(300))
        assertNull(plan.next(300))
    }

    @Test fun cancelledOrExpiredWindowsCannotRestart() {
        val stopped = plan.copy(windows = emptyList())
        assertNull(stopped.active(150))
        assertNull(stopped.next(150))
        assertEquals(setOf("always"), stopped.always)
        assertNull(plan.active(5000))
    }

    @Test fun selectionAndStrictExceptionsAreSeparate() {
        assertTrue(first.blocks("video"))
        assertFalse(first.blocks("notes"))
        assertFalse(first.blocks("browser"))
        assertFalse(second.blocks("notes"))
        assertTrue(second.blocks("browser"))
    }
}
