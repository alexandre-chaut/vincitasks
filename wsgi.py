from app import create_app

app = create_app()

if __name__ == "__main__":
    app.run(
        host="0.0.0.0",  # nosec B104 - nécessaire pour Docker
        port=8000,
        debug=False
    )
    
