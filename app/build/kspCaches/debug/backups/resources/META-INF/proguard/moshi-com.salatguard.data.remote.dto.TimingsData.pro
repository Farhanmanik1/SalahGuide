-if class com.salatguard.data.remote.dto.TimingsData
-keepnames class com.salatguard.data.remote.dto.TimingsData
-if class com.salatguard.data.remote.dto.TimingsData
-keep class com.salatguard.data.remote.dto.TimingsDataJsonAdapter {
    public <init>(com.squareup.moshi.Moshi);
}
