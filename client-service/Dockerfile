# On utilise une image Java 17 légère
FROM eclipse-temurin:17-jdk-alpine
# On crée un volume temporaire
VOLUME /tmp
# On copie le fichier compilé (.jar) dans le conteneur
COPY target/*.jar app.jar
# La commande pour démarrer l'application
ENTRYPOINT ["java","-jar","/app.jar"]