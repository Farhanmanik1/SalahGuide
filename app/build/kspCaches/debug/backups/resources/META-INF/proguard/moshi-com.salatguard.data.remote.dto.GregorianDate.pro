-if class com.salatguard.data.remote.dto.GregorianDate
-keepnames class com.salatguard.data.remote.dto.GregorianDate
-if class com.salatguard.data.remote.dto.GregorianDate
-keep class com.salatguard.data.remote.dto.GregorianDateJsonAdapter {
    public <init>(com.squareup.moshi.Moshi);
}
