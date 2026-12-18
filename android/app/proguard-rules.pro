
-keep class com.panoramasg.secureaccess.models.** { *; }

-keep class com.panoramasg.secureaccess.service.models.** { *; }

# Gson serializes the observation and its run identity by field name.
-keep class com.panoramasg.secureaccess.ServiceStateMachine$Observation { *; }
-keep class com.panoramasg.secureaccess.common.RunId { *; }
