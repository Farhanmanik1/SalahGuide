-if class com.salatguard.data.remote.dto.PrayerTimesResponse
-keepnames class com.salatguard.data.remote.dto.PrayerTimesResponse
-if class com.salatguard.data.remote.dto.PrayerTimesResponse
-keep class com.salatguard.data.remote.dto.PrayerTimesResponseJsonAdapter {
    public <init>(com.squareup.moshi.Moshi);
}
