package com.sakina.app.sakina.compass

import android.content.Context
import android.hardware.GeomagneticField
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.os.Build
import android.view.Surface
import android.view.WindowManager
import io.flutter.plugin.common.EventChannel
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.acos
import kotlin.math.sqrt

/**
 * Hardware-fused True-North compass stream using Android's TYPE_ROTATION_VECTOR
 * (gyroscope + accelerometer + calibrated magnetometer), passive magnetic field
 * monitoring for real interference & accuracy detection, tilt compensation with
 * upright remapping, screen rotation compensation, and altitude-aware
 * GeomagneticField declination correction for precision Qibla alignment.
 */
class CompassSensorHandler(private val context: Context) :
    EventChannel.StreamHandler, SensorEventListener {

    companion object {
        const val CHANNEL = "com.sakina.app.sakina/compass"
    }

    private val sensorManager =
        context.getSystemService(Context.SENSOR_SERVICE) as SensorManager

    private var eventSink: EventChannel.EventSink? = null
    private var declinationDeg: Float = 0f
    private var accuracy: Int = SensorManager.SENSOR_STATUS_ACCURACY_HIGH
    private var usingFusedSensor: Boolean = false
    private var fieldStrengthUt: Double = 45.0

    private val rotationMatrix = FloatArray(9)
    private val remappedMatrix = FloatArray(9)
    private val orientationAngles = FloatArray(3)
    private val accelValues = FloatArray(3)
    private val magValues = FloatArray(3)
    private var hasAccel = false
    private var hasMag = false

    private var lastEmitMs = 0L

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        eventSink = events
        declinationDeg = 0f
        if (arguments is Map<*, *>) {
            val lat = (arguments["lat"] as? Number)?.toFloat()
            val lng = (arguments["lng"] as? Number)?.toFloat()
            val alt = (arguments["alt"] as? Number)?.toFloat() ?: 0f
            if (lat != null && lng != null) {
                try {
                    val geo = GeomagneticField(lat, lng, alt, System.currentTimeMillis())
                    declinationDeg = geo.declination
                } catch (_: Exception) {
                    declinationDeg = 0f
                }
            }
        }

        val rotVec = sensorManager.getDefaultSensor(Sensor.TYPE_ROTATION_VECTOR)
        val geoRotVec = sensorManager.getDefaultSensor(Sensor.TYPE_GEOMAGNETIC_ROTATION_VECTOR)
        val magSensor = sensorManager.getDefaultSensor(Sensor.TYPE_MAGNETIC_FIELD)

        when {
            rotVec != null -> {
                usingFusedSensor = true
                sensorManager.registerListener(this, rotVec, SensorManager.SENSOR_DELAY_UI)
                // Passive magnetometer listener for true field strength (µT) & calibration accuracy.
                if (magSensor != null) {
                    sensorManager.registerListener(this, magSensor, SensorManager.SENSOR_DELAY_UI)
                }
            }
            geoRotVec != null -> {
                usingFusedSensor = true
                sensorManager.registerListener(this, geoRotVec, SensorManager.SENSOR_DELAY_UI)
                if (magSensor != null) {
                    sensorManager.registerListener(this, magSensor, SensorManager.SENSOR_DELAY_UI)
                }
            }
            else -> {
                usingFusedSensor = false
                val accel = sensorManager.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)
                if (accel == null || magSensor == null) {
                    eventSink?.error("NO_SENSOR", "Compass sensors unavailable on this device", null)
                    return
                }
                sensorManager.registerListener(this, accel, SensorManager.SENSOR_DELAY_UI)
                sensorManager.registerListener(this, magSensor, SensorManager.SENSOR_DELAY_UI)
            }
        }
    }

    override fun onCancel(arguments: Any?) {
        sensorManager.unregisterListener(this)
        eventSink = null
    }

    @Suppress("DEPRECATION")
    private fun screenRotationOffsetDeg(): Double {
        return try {
            val wm = context.getSystemService(Context.WINDOW_SERVICE) as WindowManager
            val rotation = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                context.display?.rotation ?: wm.defaultDisplay.rotation
            } else {
                wm.defaultDisplay.rotation
            }
            when (rotation) {
                Surface.ROTATION_90 -> 90.0
                Surface.ROTATION_180 -> 180.0
                Surface.ROTATION_270 -> 270.0
                else -> 0.0
            }
        } catch (_: Exception) {
            0.0
        }
    }

    private fun computeHeadingAndTilt(rawMatrix: FloatArray): Pair<Double, Double> {
        val rz = rawMatrix[8].toDouble().coerceIn(-1.0, 1.0)
        val tiltDeg = acos(abs(rz)) * (180.0 / PI)

        // Remap axes when held upright so compass does not flip 180°.
        val activeMatrix = if (abs(rawMatrix[7]) > 0.85f) {
            SensorManager.remapCoordinateSystem(
                rawMatrix,
                SensorManager.AXIS_X,
                SensorManager.AXIS_Z,
                remappedMatrix
            )
            remappedMatrix
        } else {
            rawMatrix
        }

        SensorManager.getOrientation(activeMatrix, orientationAngles)
        val azimuthDeg = orientationAngles[0] * (180.0 / PI)
        val screenOffset = screenRotationOffsetDeg()
        val trueHeading = ((azimuthDeg + declinationDeg + screenOffset) % 360.0 + 360.0) % 360.0
        return Pair(trueHeading, tiltDeg)
    }

    override fun onSensorChanged(event: SensorEvent?) {
        event ?: return

        if (event.sensor.type == Sensor.TYPE_MAGNETIC_FIELD) {
            System.arraycopy(event.values, 0, magValues, 0, 3)
            hasMag = true
            val mx = magValues[0].toDouble()
            val my = magValues[1].toDouble()
            val mz = magValues[2].toDouble()
            fieldStrengthUt = sqrt(mx * mx + my * my + mz * mz)
            if (usingFusedSensor) {
                // Fused rotation vector handles emitting; magnetometer only tracks µT & accuracy.
                return
            }
        }

        val now = System.currentTimeMillis()
        if (now - lastEmitMs < 35L) return // ~28 Hz smooth updates without flooding UI

        var headingTilt: Pair<Double, Double>? = null
        when (event.sensor.type) {
            Sensor.TYPE_ROTATION_VECTOR, Sensor.TYPE_GEOMAGNETIC_ROTATION_VECTOR -> {
                val safeVec = if (event.values.size > 4) event.values.copyOfRange(0, 4) else event.values
                SensorManager.getRotationMatrixFromVector(rotationMatrix, safeVec)
                headingTilt = computeHeadingAndTilt(rotationMatrix)
            }
            Sensor.TYPE_ACCELEROMETER -> {
                System.arraycopy(event.values, 0, accelValues, 0, 3)
                hasAccel = true
                if (hasMag && SensorManager.getRotationMatrix(rotationMatrix, null, accelValues, magValues)) {
                    headingTilt = computeHeadingAndTilt(rotationMatrix)
                }
            }
            Sensor.TYPE_MAGNETIC_FIELD -> {
                if (hasAccel && SensorManager.getRotationMatrix(rotationMatrix, null, accelValues, magValues)) {
                    headingTilt = computeHeadingAndTilt(rotationMatrix)
                }
            }
        }

        if (headingTilt != null && !headingTilt.first.isNaN()) {
            lastEmitMs = now
            eventSink?.success(
                mapOf(
                    "heading" to headingTilt.first,
                    "accuracy" to accuracy,
                    "fused" to usingFusedSensor,
                    "declination" to declinationDeg.toDouble(),
                    "fieldStrengthUt" to fieldStrengthUt,
                    "tiltDeg" to headingTilt.second
                )
            )
        }
    }

    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {
        if (sensor?.type == Sensor.TYPE_MAGNETIC_FIELD) {
            this.accuracy = accuracy
        } else if (!usingFusedSensor &&
            (sensor?.type == Sensor.TYPE_ROTATION_VECTOR ||
                sensor?.type == Sensor.TYPE_GEOMAGNETIC_ROTATION_VECTOR)
        ) {
            this.accuracy = accuracy
        }
    }
}
