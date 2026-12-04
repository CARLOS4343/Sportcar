from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from dados.banco import Base, engine
from autenticacao.modelos import Usuario
from autenticacao.rotas import router as autenticacao_router
from catalogo.modelos import Carro, Comentario, Favorito
from catalogo.rotas import router as catalogo_router

# Importar todos os modelos antes de criar as tabelas.
Base.metadata.create_all(bind=engine)

app = FastAPI(
    title="SportCar API",
    description="API de veículos, comentários e favoritos do SportCar.",
    version="1.0.0",
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=False,
    allow_methods=["*"],
    allow_headers=["*"],
)

app.include_router(autenticacao_router)
app.include_router(catalogo_router)


@app.get("/")
def inicio():
    return {
        "mensagem": "SportCar API funcionando!",
        "status": "online",
    }
