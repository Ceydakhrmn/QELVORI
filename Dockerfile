# Builds the whole app into one image: the Flutter web version is served by the Spring Boot backend,
# so the page and the API share one address. Used for hosting (see render.yaml).

# 1. Flutter web app
FROM debian:bookworm-slim AS web
ARG FLUTTER_VERSION=3.47.9
RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates curl git unzip xz-utils \
    && rm -rf /var/lib/apt/lists/*
RUN curl -fsSL "https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/flutter_linux_${FLUTTER_VERSION}-stable.tar.xz" \
    | tar -xJ -C /opt \
    && git config --global --add safe.directory /opt/flutter
ENV PATH="/opt/flutter/bin:${PATH}"
RUN flutter config --no-analytics --enable-web >/dev/null && flutter precache --web
WORKDIR /src/mobile
COPY mobile/pubspec.yaml mobile/pubspec.lock ./
RUN flutter pub get
COPY mobile/ ./
RUN flutter build web --release --no-web-resources-cdn --dart-define=SAME_ORIGIN_API=true

# 2. Backend, with the web app as its static files
FROM eclipse-temurin:25-jdk AS backend
WORKDIR /src/backend
COPY backend/.mvn .mvn
COPY backend/mvnw backend/pom.xml ./
RUN ./mvnw -B -q dependency:go-offline
COPY backend/src src
COPY --from=web /src/mobile/build/web src/main/resources/static
RUN ./mvnw -B -q package -DskipTests && cp target/*.jar /app.jar

# 3. Runtime
FROM eclipse-temurin:25-jre
RUN useradd --system --uid 10001 qelvori
USER qelvori
COPY --from=backend /app.jar /app/app.jar
# sized for small hosting plans (512 MB of memory)
ENV JAVA_TOOL_OPTIONS="-XX:MaxRAMPercentage=70 -XX:+UseSerialGC -Xss512k -XX:TieredStopAtLevel=1"
EXPOSE 8080
ENTRYPOINT ["java", "-jar", "/app/app.jar"]
