FROM python:3.11-slim

# Install Ghostscript
RUN apt-get update && \
    apt-get install -y ghostscript && \
    rm -rf /var/lib/apt/lists/*

# Set working directory
WORKDIR /app

# Copy only backend files
COPY python_backend/ /app/

# Install Python dependencies
RUN pip install --no-cache-dir -r requirements.txt

# Expose Render port
EXPOSE 10000

# Start the Flask app
CMD ["gunicorn", "app:app", "--bind", "0.0.0.0:10000"]