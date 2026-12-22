# Official Cirrus Labs Flutter image (includes Flutter + Dart SDK + Web/Android tooling)
FROM ghcr.io/cirruslabs/flutter:stable

WORKDIR /app

# Pre-cache Flutter dependencies
COPY pubspec.yaml pubspec.lock* ./
RUN flutter pub get

# Copy app source
COPY . .

EXPOSE 8085

# Run Flutter Web dev server accessible from host browser at http://localhost:8085
CMD ["flutter", "run", "-d", "web-server", "--web-hostname", "0.0.0.0", "--web-port", "8085"]
