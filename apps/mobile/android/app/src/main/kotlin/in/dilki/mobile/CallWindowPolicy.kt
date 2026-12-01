package `in`.dilki.mobile

/** Device callbacks describe placement; they never grant a new camera or call. */
internal class CallWindowPolicy {
    var active = false
    var video = false
    var screen = false
    var screenKnown = false
    var allowPip = true
    var pip = false
    var transitioning = false
    var stashed = false
    var started = true
    var resumed = true
    var locked = false
    var cameraArmed = false
    val canEnter get() = active && video && screen && allowPip && started && !locked
    val compact get() = pip || transitioning
    val cameraVisible get() = started && !locked && !stashed && ((resumed && (!screenKnown || screen)) || (compact && cameraArmed))
}
