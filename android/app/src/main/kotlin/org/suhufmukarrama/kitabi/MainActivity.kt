package org.suhufmukarrama.kitabi

import android.Manifest
import android.content.Context
import android.content.pm.PackageManager
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.location.Location
import android.location.LocationListener
import android.location.LocationManager
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

/**
 * بوصلة القبلة بقنوات منصة أندرويد مباشرة، من غير أي مكتبة خارجية
 * ولا Google Play Services (شرط F-Droid والخصوصية):
 * - موقع الجهاز من LocationManager (GPS/شبكة) بإذن موقع.
 * - اتجاه الموبايل من حساس الدوران (rotation vector)، وبديله
 *   التسارع + المغناطيسي لو الأول مش موجود.
 */
class MainActivity : FlutterActivity() {
    private var locationResult: MethodChannel.Result? = null
    private var locationListener: LocationListener? = null
    private val handler = Handler(Looper.getMainLooper())

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "kitabi/qibla")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getLocation" -> getLocation(result)
                    else -> result.notImplemented()
                }
            }
        EventChannel(flutterEngine.dartExecutor.binaryMessenger, "kitabi/compass")
            .setStreamHandler(CompassStreamHandler(this))
    }

    private fun hasLocationPermission(): Boolean =
        ContextCompat.checkSelfPermission(
            this, Manifest.permission.ACCESS_FINE_LOCATION
        ) == PackageManager.PERMISSION_GRANTED ||
            ContextCompat.checkSelfPermission(
                this, Manifest.permission.ACCESS_COARSE_LOCATION
            ) == PackageManager.PERMISSION_GRANTED

    private fun getLocation(result: MethodChannel.Result) {
        if (!hasLocationPermission()) {
            locationResult = result
            ActivityCompat.requestPermissions(
                this,
                arrayOf(
                    Manifest.permission.ACCESS_FINE_LOCATION,
                    Manifest.permission.ACCESS_COARSE_LOCATION
                ),
                LOCATION_REQUEST
            )
            return
        }
        fetchLocation(result)
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode != LOCATION_REQUEST) return
        val result = locationResult ?: return
        locationResult = null
        if (hasLocationPermission()) {
            fetchLocation(result)
        } else {
            result.error("permission_denied", "إذن الموقع اترفض", null)
        }
    }

    private fun fetchLocation(result: MethodChannel.Result) {
        val manager = getSystemService(Context.LOCATION_SERVICE) as LocationManager
        val providers = listOf(
            LocationManager.GPS_PROVIDER,
            LocationManager.NETWORK_PROVIDER,
            LocationManager.PASSIVE_PROVIDER
        ).filter { manager.allProviders.contains(it) }
        if (providers.isEmpty()) {
            result.error("no_provider", "مفيش مصدر موقع على الجهاز", null)
            return
        }
        // آخر موقع معروف لو حديث كفاية (أقل من ساعة) يرجع على طول.
        var best: Location? = null
        for (provider in providers) {
            try {
                val loc = manager.getLastKnownLocation(provider)
                if (loc != null && (best == null || loc.time > best.time)) best = loc
            } catch (_: SecurityException) {
            }
        }
        if (best != null && System.currentTimeMillis() - best.time < 60 * 60 * 1000) {
            result.success(mapOf("lat" to best.latitude, "lng" to best.longitude))
            return
        }
        // مفيش موقع حديث: طلب تحديث واحد بمهلة ٢٠ ثانية،
        // وبعدها آخر معروف لو موجود أو خطأ واضح.
        var done = false
        val listener = object : LocationListener {
            override fun onLocationChanged(location: Location) {
                if (done) return
                done = true
                stopListening(manager, this)
                result.success(
                    mapOf("lat" to location.latitude, "lng" to location.longitude)
                )
            }

            @Deprecated("Deprecated in Java")
            override fun onStatusChanged(provider: String?, status: Int, extras: Bundle?) {}
            override fun onProviderEnabled(provider: String) {}
            override fun onProviderDisabled(provider: String) {}
        }
        locationListener = listener
        try {
            for (provider in providers) {
                if (manager.isProviderEnabled(provider)) {
                    manager.requestLocationUpdates(provider, 0L, 0f, listener, Looper.getMainLooper())
                }
            }
        } catch (_: SecurityException) {
            result.error("permission_denied", "إذن الموقع اترفض", null)
            return
        }
        handler.postDelayed({
            if (done) return@postDelayed
            done = true
            stopListening(manager, listener)
            if (best != null) {
                result.success(mapOf("lat" to best.latitude, "lng" to best.longitude))
            } else {
                result.error("timeout", "الموقع ما اتحددش، اتأكد إن GPS شغال", null)
            }
        }, 20_000)
    }

    private fun stopListening(manager: LocationManager, listener: LocationListener) {
        try {
            manager.removeUpdates(listener)
        } catch (_: Exception) {
        }
        if (locationListener === listener) locationListener = null
    }

    companion object {
        private const val LOCATION_REQUEST = 4101
    }
}

/** بث اتجاه الموبايل بالدرجات من الشمال المغناطيسي (٠–٣٦٠). */
private class CompassStreamHandler(private val context: Context) :
    EventChannel.StreamHandler, SensorEventListener {
    private val sensorManager =
        context.getSystemService(Context.SENSOR_SERVICE) as SensorManager
    private var sink: EventChannel.EventSink? = null
    private var rotationSensor: Sensor? = null
    private var accelSensor: Sensor? = null
    private var magnetSensor: Sensor? = null
    private var gravity: FloatArray? = null
    private var geomagnetic: FloatArray? = null

    override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
        sink = events
        rotationSensor = sensorManager.getDefaultSensor(Sensor.TYPE_ROTATION_VECTOR)
        if (rotationSensor != null) {
            sensorManager.registerListener(
                this, rotationSensor, SensorManager.SENSOR_DELAY_UI
            )
            return
        }
        accelSensor = sensorManager.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)
        magnetSensor = sensorManager.getDefaultSensor(Sensor.TYPE_MAGNETIC_FIELD)
        if (accelSensor == null || magnetSensor == null) {
            events.error("no_sensor", "الجهاز مفيهوش حساس بوصلة", null)
            return
        }
        sensorManager.registerListener(this, accelSensor, SensorManager.SENSOR_DELAY_UI)
        sensorManager.registerListener(this, magnetSensor, SensorManager.SENSOR_DELAY_UI)
    }

    override fun onCancel(arguments: Any?) {
        sensorManager.unregisterListener(this)
        sink = null
    }

    override fun onSensorChanged(event: SensorEvent) {
        val rotationMatrix = FloatArray(9)
        when (event.sensor.type) {
            Sensor.TYPE_ROTATION_VECTOR -> {
                SensorManager.getRotationMatrixFromVector(rotationMatrix, event.values)
            }
            Sensor.TYPE_ACCELEROMETER -> {
                gravity = event.values.clone()
                if (!computeFromGravityMagnet(rotationMatrix)) return
            }
            Sensor.TYPE_MAGNETIC_FIELD -> {
                geomagnetic = event.values.clone()
                if (!computeFromGravityMagnet(rotationMatrix)) return
            }
            else -> return
        }
        val orientation = FloatArray(3)
        SensorManager.getOrientation(rotationMatrix, orientation)
        var heading = Math.toDegrees(orientation[0].toDouble())
        if (heading < 0) heading += 360
        sink?.success(heading)
    }

    private fun computeFromGravityMagnet(rotationMatrix: FloatArray): Boolean {
        val g = gravity ?: return false
        val m = geomagnetic ?: return false
        return SensorManager.getRotationMatrix(rotationMatrix, null, g, m)
    }

    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {}
}
