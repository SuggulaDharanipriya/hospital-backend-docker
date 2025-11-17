# ---------- Build stage ----------
# requires BuildKit for --mount=type=cache (recommended)
FROM maven:3.9-eclipse-temurin-21 AS build
WORKDIR /app

# Copy only pom to cache dependencies
COPY pom.xml ./
RUN --mount=type=cache,target=/root/.m2 mvn -B -DskipTests dependency:go-offline

# Copy sources and build
COPY src ./src
RUN --mount=type=cache,target=/root/.m2 mvn -B -DskipTests package

# ---------- Run stage ----------
FROM eclipse-temurin:21-jre-alpine
WORKDIR /app

# add non-root user
RUN addgroup -S appgroup && adduser -S appuser -G appgroup

# copy jar and set permissions
COPY --from=build /app/target/*.jar /app/app.jar
RUN chown appuser:appgroup /app/app.jar

USER appuser
ENV JAVA_OPTS=""

# make sure this matches your Spring port (server.port)
EXPOSE 8081

ENTRYPOINT ["sh","-c","exec java $JAVA_OPTS -jar /app/app.jar"]

# optional healthcheck (uncomment if you expose actuator or an endpoint)
# HEALTHCHECK --interval=30s --timeout=5s --start-period=20s --retries=3 \
#   CMD wget -qO- --timeout=2 http://localhost:8081/actuator/health || exit 1
