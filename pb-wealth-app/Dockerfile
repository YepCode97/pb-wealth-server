FROM maven:3.9.9-eclipse-temurin-17 AS builder
WORKDIR /workspace
COPY pom.xml ./
COPY pb-wealth-framework/pom.xml pb-wealth-framework/
COPY pb-wealth-app/pom.xml pb-wealth-app/
RUN mvn -B -q dependency:go-offline
COPY pb-wealth-framework/src pb-wealth-framework/src
COPY pb-wealth-app/src pb-wealth-app/src
RUN mvn -B clean package -DskipTests -pl pb-wealth-app -am

FROM eclipse-temurin:17-jre-alpine
WORKDIR /app
ENV TZ=Asia/Hong_Kong
RUN apk add --no-cache tzdata wget && ln -snf /usr/share/zoneinfo/$TZ /etc/localtime && echo $TZ > /etc/timezone
COPY --from=builder /workspace/pb-wealth-app/target/pb-wealth-app-*.jar app.jar
EXPOSE 8080
ENTRYPOINT ["java", "-XX:+UseContainerSupport", "-XX:MaxRAMPercentage=75.0", "-jar", "app.jar"]
