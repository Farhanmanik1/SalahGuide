-if class com.salatguard.data.remote.dto.MethodInfo
-keepnames class com.salatguard.data.remote.dto.MethodInfo
-if class com.salatguard.data.remote.dto.MethodInfo
-keep class com.salatguard.data.remote.dto.MethodInfoJsonAdapter {
    public <init>(com.squareup.moshi.Moshi);
}
