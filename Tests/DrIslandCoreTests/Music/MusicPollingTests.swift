import Testing

@testable import DrIslandCore

@Suite struct MusicPollingTests {
    @Test func readsOftenOnlyWhileOpen() {
        #expect(MusicPolling.interval(islandOpen: true, screensActive: true) == MusicPolling.open)
        #expect(MusicPolling.interval(islandOpen: false, screensActive: true) == MusicPolling.closed)
        #expect(MusicPolling.open < MusicPolling.closed)
    }

    @Test func readsMoreOftenWhileTheClosedIslandShowsMusic() {
        #expect(MusicPolling.interval(islandOpen: false, screensActive: true, showsPlaying: true) == MusicPolling.playing)
        #expect(MusicPolling.interval(islandOpen: true, screensActive: true, showsPlaying: true) == MusicPolling.open)
        #expect(MusicPolling.interval(islandOpen: false, screensActive: false, showsPlaying: true) == nil)
        #expect(MusicPolling.open < MusicPolling.playing && MusicPolling.playing < MusicPolling.closed)
    }

    @Test func stopsWhileScreensSleepOrAreLocked() {
        #expect(MusicPolling.interval(islandOpen: true, screensActive: false) == nil)
        #expect(MusicPolling.interval(islandOpen: false, screensActive: false) == nil)
    }
}
