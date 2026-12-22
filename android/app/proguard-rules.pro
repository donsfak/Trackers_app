# MediaPipe's profiler and graph-template classes are referenced by
# flutter_gemma's MediaPipe build but not shipped with it; nothing calls them.
-dontwarn com.google.mediapipe.proto.CalculatorProfileProto$CalculatorProfile
-dontwarn com.google.mediapipe.proto.GraphTemplateProto$CalculatorGraphTemplate
