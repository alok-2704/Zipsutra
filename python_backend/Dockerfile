FROM python:3.11-slim

# Install Ghostscript
RUN apt-get update && \
    apt-get install -y ghostscript && \
    rm -rf /var/lib/apt/lists/*

# Set working directory
WORKDIR /app

# Copy files
COPY . .

# Install Python dependencies
RUN pip install --no-cache-dir -r requirements.txt

# Start Flask app
CMD ["gunicorn", "app:app", "--bind", "0.0.0.0:10000"]