FROM python:3.12-slim
WORKDIR /srv
RUN pip install --no-cache-dir "psycopg[binary]==3.2.*"
COPY app.py .
RUN useradd -r -u 10001 notes
USER notes
EXPOSE 5000
CMD ["python", "app.py"]
