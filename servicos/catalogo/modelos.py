from sqlalchemy import Column, Integer, String, Text, DateTime, ForeignKey, Numeric, UniqueConstraint, func
from dados.banco import Base


class Carro(Base):
    __tablename__ = "carros"

    id = Column(Integer, primary_key=True, index=True)
    fabricante = Column(String(100), nullable=False)
    nome = Column(String(150), nullable=False)
    descricao = Column(Text, nullable=False)
    ano = Column(Integer, nullable=True)
    potencia = Column(Integer, nullable=True)
    cilindrada = Column(String(50), nullable=True)
    preco = Column(Numeric(12, 2), nullable=True)
    imagem = Column(String(500), nullable=True)
    criado_em = Column(DateTime, server_default=func.now())


class Comentario(Base):
    __tablename__ = "comentarios"

    id = Column(Integer, primary_key=True, index=True)
    carro_id = Column(Integer, ForeignKey("carros.id", ondelete="CASCADE"), nullable=False, index=True)
    usuario_id = Column(Integer, ForeignKey("usuarios.id", ondelete="CASCADE"), nullable=False, index=True)
    conteudo = Column(Text, nullable=False)
    criado_em = Column(DateTime, server_default=func.now())


class Favorito(Base):
    __tablename__ = "favoritos"
    __table_args__ = (UniqueConstraint("carro_id", "usuario_id", name="uq_favorito_carro_usuario"),)

    id = Column(Integer, primary_key=True, index=True)
    carro_id = Column(Integer, ForeignKey("carros.id", ondelete="CASCADE"), nullable=False, index=True)
    usuario_id = Column(Integer, ForeignKey("usuarios.id", ondelete="CASCADE"), nullable=False, index=True)
    criado_em = Column(DateTime, server_default=func.now())
