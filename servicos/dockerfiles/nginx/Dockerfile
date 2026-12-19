FROM nginx:latest

# Copia as imagens para dentro do container e libera a leitura para o nginx.
COPY imagens/ /usr/share/nginx/html/
RUN chmod -R a+rX /usr/share/nginx/html
