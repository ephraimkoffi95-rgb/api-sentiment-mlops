# ==========================================================
# ETAPE 1 : CONSTRUCTION DES DEPENDANCES
# ==========================================================
FROM python:3.12-slim AS builder

WORKDIR /build

# Copier uniquement les dépendances
COPY requirements.txt .

# Installer les bibliothèques dans un dossier dédié
RUN pip install \
    --no-cache-dir \
    --prefix=/install \
    -r requirements.txt


# ==========================================================
# ETAPE 2 : IMAGE FINALE DE PRODUCTION
# ==========================================================

FROM python:3.12-slim AS runtime

# Eviter les fichiers Python .pyc
ENV PYTHONDONTWRITEBYTECODE=1

# Afficher immédiatement les logs
ENV PYTHONUNBUFFERED=1

# Dossier de travail
WORKDIR /app

# Copier les dépendances installées
COPY --from=builder /install /usr/local

# Copier le code source
COPY app/ ./app/

# Copier les modèles de Machine Learning
COPY models/ ./models/

# Créer un utilisateur non-root
RUN useradd --create-home --uid 10001 appuser \
    && chown -R appuser:appuser /app

# Utilisateur d'exécution
USER appuser

# Port de l'API
EXPOSE 8000

# Vérification de santé
HEALTHCHECK --interval=30s \
    --timeout=5s \
    --start-period=60s \
    --retries=3 \
    CMD python -c "import urllib.request; urllib.request.urlopen('http://127.0.0.1:8000/health/live', timeout=3)" || exit 1

# Démarrage de FastAPI
CMD ["uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8000"]
