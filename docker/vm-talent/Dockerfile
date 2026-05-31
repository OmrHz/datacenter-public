FROM esi-network-tools:latest
RUN mkdir -p /www && printf 'OK\n' > /www/health
COPY index.html /www/index.html
EXPOSE 80
CMD ["httpd", "-f", "-p", "0.0.0.0:80", "-h", "/www"]
