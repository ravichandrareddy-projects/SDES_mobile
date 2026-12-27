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

    @Test fun previewsNeverStartBlockingOrReplaceTimerBoundaries() {
        val read = first.copy(start = 600_000, end = 900_000)
        val write = second.copy(start = 900_000, end = 1_500_000)
        val agenda = plan.copy(windows = listOf(read, write))
        assertEquals(read, agenda.nextReminder(299_999))
        assertNull(agenda.dueReminder(299_999))
        assertEquals(read, agenda.dueReminder(300_000))
        assertEquals(write, agenda.nextReminder(300_000))
        assertNull(agenda.active(300_000))
        assertEquals(600_000L, agenda.next(300_000))
        assertEquals(write, agenda.dueReminder(600_000))
        assertEquals(read, agenda.active(600_000))
        val close = write.copy(start = 720_000)
        val nearby = agenda.copy(windows = listOf(read, close))
        assertEquals(read, nearby.dueReminder(419_999))
        assertEquals(close, nearby.dueReminder(420_000))
        assertNull(agenda.dueReminder(900_000))
        assertNull(agenda.copy(windows = listOf(write)).dueReminder(300_000))
        assertNull(agenda.copy(windows = emptyList()).nextReminder(0))
    }
}
