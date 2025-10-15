# Étape 1 : utiliser l'image Python officielle
FROM python:3.11-slim

# Étape 2 : définir le répertoire de travail dans le container
WORKDIR /app

# Étape 3 : copier le fichier Python dans le container
COPY app.py .

# Étape 4 : installer Flask dans le container
RUN pip install flask

# Étape 5 : exposer le port 5000
EXPOSE 5000

# Étape 6 : définir la commande pour lancer l'application
CMD ["python", "app.py"]
