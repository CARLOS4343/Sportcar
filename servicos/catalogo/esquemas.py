from pydantic import BaseModel, Field
from typing import Optional


class CarroCriacao(BaseModel):
    fabricante: str = Field(min_length=1, max_length=100)
    nome: str = Field(min_length=1, max_length=150)
    descricao: str
    ano: Optional[int] = None
    potencia: Optional[int] = None
    cilindrada: Optional[str] = None
    preco: Optional[float] = None
    imagem: Optional[str] = None


class ComentarioCriacao(BaseModel):
    conteudo: str = Field(min_length=1, max_length=2000)
