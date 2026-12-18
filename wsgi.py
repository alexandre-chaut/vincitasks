from app import create_app

app = create_app()

if __name__ == "__main__":
    app.run(
        host="127.0.0.1",  # nosec B104 - nécessaire pour Docker
        port=8000,
        debug=False
    )
