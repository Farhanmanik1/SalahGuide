-if class com.salatguard.data.remote.dto.Timings
-keepnames class com.salatguard.data.remote.dto.Timings
-if class com.salatguard.data.remote.dto.Timings
-keep class com.salatguard.data.remote.dto.TimingsJsonAdapter {
    public <init>(com.squareup.moshi.Moshi);
}
