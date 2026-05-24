# On remplace node:18-alpine par node:22-alpine
FROM node:22-alpine AS build
WORKDIR /app

# On installe d'abord les dépendances
COPY package*.json ./
RUN npm install

# On copie le reste du code et on lance la compilation
COPY . .
RUN npm run build --configuration=production

# ==========================================
# Étape 2 : Serveur web Nginx
# ==========================================
FROM nginx:alpine

COPY --from=build /app/dist/miage-bank-frontend/browser /usr/share/nginx/html

# Configuration magique avec le Reverse Proxy vers l'API Gateway
RUN echo 'server { \
    listen 80; \
    \
    # 1. Gérer l"application Angular (SPA) \
    location / { \
        root /usr/share/nginx/html; \
        index index.html index.htm; \
        try_files $uri $uri/ /index.html; \
    } \
    \
    # 2. Rediriger toutes les requêtes /api vers ton API Gateway Docker \
    location /api/ { \
        proxy_pass http://api-gateway:8080/; \
        proxy_set_header Host $host; \
        proxy_set_header X-Real-IP $remote_addr; \
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for; \
    } \
}' > /etc/nginx/conf.d/default.conf

EXPOSE 80
CMD ["nginx", "-g", "daemon off;"]
