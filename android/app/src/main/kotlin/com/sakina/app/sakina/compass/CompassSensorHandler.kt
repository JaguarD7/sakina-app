package com.sakina.app.sakina.compass

import android.content.Context
import android.hardware.GeomagneticField
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import io.flutter.plugin.common.EventChannel
import kotlin.math.PI

/**
 * Hardware-fused True-North compass stream using Android's TYPE_ROTATION_VECTOR
 * (gyroscope + accelerometer + calibrated magnetometer), with automatic fallback
 * and GeomagneticField declination correction for precise Qibla alignment.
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

    private val rotationMatrix = FloatArray(9)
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
            if (lat != null && lng != null) {
                try {
                    val geo = GeomagneticField(lat, lng, 0f, System.currentTimeMillis())
                    declinationDeg = geo.declination
                } catch (_: Exception) {
                    declinationDeg = 0f
                }
            }
        }

        val rotVec = sensorManager.getDefaultSensor(Sensor.TYPE_ROTATION_VECTOR)
        val geoRotVec = sensorManager.getDefaultSensor(Sensor.TYPE_GEOMAGNETIC_ROTATION_VECTOR)

        when {
            rotVec != null -> {
                usingFusedSensor = true
                sensorManager.registerListener(this, rotVec, SensorManager.SENSOR_DELAY_UI)
            }
            geoRotVec != null -> {
                usingFusedSensor = true
                sensorManager.registerListener(this, geoRotVec, SensorManager.SENSOR_DELAY_UI)
            }
            else -> {
                usingFusedSensor = false
                val accel = sensorManager.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)
                val mag = sensorManager.getDefaultSensor(Sensor.TYPE_MAGNETIC_FIELD)
                if (accel == null || mag == null) {
                    eventSink?.error("NO_SENSOR", "Compass sensors unavailable on this device", null)
                    return
                }
                sensorManager.registerListener(this, accel, SensorManager.SENSOR_DELAY_UI)
                sensorManager.registerListener(this, mag, SensorManager.SENSOR_DELAY_UI)
            }
        }
    }

    override fun onCancel(arguments: Any?) {
        sensorManager.unregisterListener(this)
        eventSink = null
    }

    override fun onSensorChanged(event: SensorEvent?) {
        event ?: return
        val now = System.currentTimeMillis()
        if (now - lastEmitMs < 35L) return // ~28 Hz smooth updates without flooding UI

        var headingDeg: Double? = null
        when (event.sensor.type) {
            Sensor.TYPE_ROTATION_VECTOR, Sensor.TYPE_GEOMAGNETIC_ROTATION_VECTOR -> {
                val safeVec = if (event.values.size > 4) event.values.copyOfRange(0, 4) else event.values
                SensorManager.getRotationMatrixFromVector(rotationMatrix, safeVec)
                SensorManager.getOrientation(rotationMatrix, orientationAngles)
                val azimuthDeg = orientationAngles[0] * (180.0 / PI)
                headingDeg = ((azimuthDeg + declinationDeg) % 360.0 + 360.0) % 360.0
            }
            Sensor.TYPE_ACCELEROMETER -> {
                System.arraycopy(event.values, 0, accelValues, 0, 3)
                hasAccel = true
                if (hasMag && SensorManager.getRotationMatrix(rotationMatrix, null, accelValues, magValues)) {
                    SensorManager.getOrientation(rotationMatrix, orientationAngles)
                    val azimuthDeg = orientationAngles[0] * (180.0 / PI)
                    headingDeg = ((azimuthDeg + declinationDeg) % 360.0 + 360.0) % 360.0
                }
            }
            Sensor.TYPE_MAGNETIC_FIELD -> {
                System.arraycopy(event.values, 0, magValues, 0, 3)
                hasMag = true
                if (hasAccel && SensorManager.getRotationMatrix(rotationMatrix, null, accelValues, magValues)) {
                    SensorManager.getOrientation(rotationMatrix, orientationAngles)
                    val azimuthDeg = orientationAngles[0] * (180.0 / PI)
                    headingDeg = ((azimuthDeg + declinationDeg) % 360.0 + 360.0) % 360.0
                }
            }
        }

        if (headingDeg != null && !headingDeg.isNaN()) {
            lastEmitMs = now
            eventSink?.success(
                mapOf(
                    "heading" to headingDeg,
                    "accuracy" to accuracy,
                    "fused" to usingFusedSensor
                )
            )
        }
    }

    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {
        if (sensor?.type == Sensor.TYPE_MAGNETIC_FIELD ||
            sensor?.type == Sensor.TYPE_ROTATION_VECTOR ||
            sensor?.type == Sensor.TYPE_GEOMAGNETIC_ROTATION_VECTOR
        ) {
            this.accuracy = accuracy
        }
    }
}
