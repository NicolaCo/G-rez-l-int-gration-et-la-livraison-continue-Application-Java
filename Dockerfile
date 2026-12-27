# syntax=docker/dockerfile:1

############################
# Étape 1 : build (Gradle / JDK)
############################
FROM eclipse-temurin:21-jdk-jammy AS build
WORKDIR /app

# Wrapper + fichiers de build copiés en premier pour mettre en cache les dépendances
COPY gradlew settings.gradle build.gradle ./
COPY gradle ./gradle
RUN chmod +x gradlew

# Pré-téléchargement des dépendances (couche cache tant que le build ne change pas)
RUN ./gradlew --no-daemon dependencies || true

# Copie des sources (inclut src/main/resources/specs/openapi.yaml, requis par openApiGenerate)
COPY src ./src

# Construction du WAR exécutable Spring Boot (génération OpenAPI incluse via compileJava)
RUN ./gradlew --no-daemon bootWar -x test

############################
# Étape 2 : runtime (JRE uniquement)
############################
FROM eclipse-temurin:21-jre-jammy AS runtime
WORKDIR /app

# Exécution en utilisateur non-root
RUN groupadd --system app && useradd --system --gid app --home /app app

COPY --from=build /app/build/libs/*.war /app/app.war
RUN chown app:app /app/app.war

USER app
EXPOSE 8080

ENTRYPOINT ["java", "-jar", "/app/app.war"]
