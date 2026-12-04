from decimal import Decimal
from fastapi import APIRouter, Depends, HTTPException, status, Query
from sqlalchemy.orm import Session
from sqlalchemy import func
from sqlalchemy import or_

from dados.banco import obter_banco
from autenticacao.modelos import Usuario
from autenticacao.seguranca import usuario_autenticado, usuario_opcional
from catalogo.modelos import Carro, Comentario, Favorito
from catalogo.esquemas import CarroCriacao, ComentarioCriacao

router = APIRouter(tags=["Carros, comentários e favoritos"])


def quantidade_favoritos(banco: Session, carro_id: int) -> int:
    return banco.query(Favorito).filter(Favorito.carro_id == carro_id).count()


def carro_publico(carro: Carro, banco: Session) -> dict:
    return {
        "_id": carro.id,
        "company": {"name": carro.fabricante},
        "product": {
            "name": carro.nome,
            "description": carro.descricao,
            "price": float(carro.preco) if carro.preco is not None else None,
            "image": carro.imagem,
            "year": carro.ano,
        },
        "likes": quantidade_favoritos(banco, carro.id),
    }

@router.get("/carros")
def listar_carros(
    ultimo_id: int = Query(default=0, ge=0),
    limite: int = Query(default=3, ge=1, le=50),
    busca: str = Query(default=""),
    banco: Session = Depends(obter_banco),
    usuario: Usuario | None = Depends(usuario_opcional),
):
    consulta = banco.query(Carro)

    termo = busca.strip()

    if termo:
        consulta = consulta.filter(
            or_(
                Carro.nome.ilike(f"%{termo}%"),
                Carro.fabricante.ilike(f"%{termo}%"),
            )
        )

    carros = (
        consulta
        .filter(Carro.id > ultimo_id)
        .order_by(Carro.id.asc())
        .limit(limite + 1)
        .all()
    )

    tem_mais = len(carros) > limite
    carros = carros[:limite]

    resultado = []

    for carro in carros:
        dados = carro_publico(carro, banco)

        if usuario is not None:
            dados["product"]["potencia"] = carro.potencia
            dados["product"]["cilindrada"] = carro.cilindrada

        resultado.append(dados)

    return {
        "carros": resultado,
        "ultimo_id": carros[-1].id if carros else ultimo_id,
        "tem_mais": tem_mais,
    }
def obter_carro(carro_id: int, banco: Session = Depends(obter_banco)):
    carro = banco.query(Carro).filter(Carro.id == carro_id).first()
    if carro is None:
        raise HTTPException(status_code=404, detail="Carro não encontrado.")
    return carro_publico(carro, banco)


@router.get("/carros/{carro_id}/detalhes-tecnicos")
def obter_detalhes_tecnicos(
    carro_id: int,
    banco: Session = Depends(obter_banco),
    usuario: Usuario = Depends(usuario_autenticado),
):
    carro = banco.query(Carro).filter(Carro.id == carro_id).first()
    if carro is None:
        raise HTTPException(status_code=404, detail="Carro não encontrado.")

    dados = carro_publico(carro, banco)
    dados["product"]["potencia"] = carro.potencia
    dados["product"]["cilindrada"] = carro.cilindrada
    return dados


@router.post("/carros", status_code=status.HTTP_201_CREATED)
def cadastrar_carro(
    dados: CarroCriacao,
    banco: Session = Depends(obter_banco),
    usuario: Usuario = Depends(usuario_autenticado),
):
    carro = Carro(**dados.model_dump())
    banco.add(carro)
    banco.commit()
    banco.refresh(carro)
    return carro_publico(carro, banco)
@router.put("/carros/{carro_id}")
def editar_carro(
    carro_id: int,
    dados: CarroCriacao,
    banco: Session = Depends(obter_banco),
    usuario: Usuario = Depends(usuario_autenticado),
):
    carro = banco.query(Carro).filter(
        Carro.id == carro_id
    ).first()

    if carro is None:
        raise HTTPException(
            status_code=404,
            detail="Carro não encontrado."
        )

    for campo, valor in dados.model_dump().items():
        setattr(carro, campo, valor)

    banco.commit()
    banco.refresh(carro)

    return carro_publico(carro, banco)

@router.get("/carros/{carro_id}/comentarios")
def listar_comentarios(carro_id: int, banco: Session = Depends(obter_banco)):
    existe = banco.query(Carro.id).filter(Carro.id == carro_id).first()
    if existe is None:
        raise HTTPException(status_code=404, detail="Carro não encontrado.")

    comentarios = (
        banco.query(Comentario, Usuario)
        .join(Usuario, Usuario.id == Comentario.usuario_id)
        .filter(Comentario.carro_id == carro_id)
        .order_by(Comentario.criado_em.asc(), Comentario.id.asc())
        .all()
    )

    return [
        {
            "_id": comentario.id,
            "productId": comentario.carro_id,
            "datetime": comentario.criado_em.isoformat() if comentario.criado_em else None,
            "content": comentario.conteudo,
            "user": {
                "userId": usuario.id,
                "email": usuario.email,
                "name": usuario.nome,
            },
        }
        for comentario, usuario in comentarios
    ]


@router.post("/carros/{carro_id}/comentarios", status_code=status.HTTP_201_CREATED)
def adicionar_comentario(
    carro_id: int,
    dados: ComentarioCriacao,
    banco: Session = Depends(obter_banco),
    usuario: Usuario = Depends(usuario_autenticado),
):
    carro = banco.query(Carro).filter(Carro.id == carro_id).first()
    if carro is None:
        raise HTTPException(status_code=404, detail="Carro não encontrado.")

    comentario = Comentario(
        carro_id=carro_id,
        usuario_id=usuario.id,
        conteudo=dados.conteudo.strip(),
    )
    if not comentario.conteudo:
        raise HTTPException(status_code=422, detail="O comentário não pode ficar vazio.")

    banco.add(comentario)
    banco.commit()
    banco.refresh(comentario)

    return {
        "_id": comentario.id,
        "productId": comentario.carro_id,
        "datetime": comentario.criado_em.isoformat() if comentario.criado_em else None,
        "content": comentario.conteudo,
        "user": {
            "userId": usuario.id,
            "email": usuario.email,
            "name": usuario.nome,
        },
    }


@router.delete("/comentarios/{comentario_id}")
def excluir_comentario(
    comentario_id: int,
    banco: Session = Depends(obter_banco),
    usuario: Usuario = Depends(usuario_autenticado),
):
    comentario = banco.query(Comentario).filter(Comentario.id == comentario_id).first()
    if comentario is None:
        raise HTTPException(status_code=404, detail="Comentário não encontrado.")
    if comentario.usuario_id != usuario.id:
        raise HTTPException(status_code=403, detail="Você só pode excluir seus próprios comentários.")

    banco.delete(comentario)
    banco.commit()
    return {"mensagem": "Comentário excluído."}


@router.get("/carros/{carro_id}/favorito")
def consultar_favorito(
    carro_id: int,
    banco: Session = Depends(obter_banco),
    usuario: Usuario = Depends(usuario_autenticado),
):
    favorito = banco.query(Favorito).filter(
        Favorito.carro_id == carro_id,
        Favorito.usuario_id == usuario.id,
    ).first()
    return {"favoritado": favorito is not None, "likes": quantidade_favoritos(banco, carro_id)}


@router.post("/carros/{carro_id}/favorito")
def alternar_favorito(
    carro_id: int,
    banco: Session = Depends(obter_banco),
    usuario: Usuario = Depends(usuario_autenticado),
):
    carro = banco.query(Carro).filter(Carro.id == carro_id).first()
    if carro is None:
        raise HTTPException(status_code=404, detail="Carro não encontrado.")

    favorito = banco.query(Favorito).filter(
        Favorito.carro_id == carro_id,
        Favorito.usuario_id == usuario.id,
    ).first()

    if favorito:
        banco.delete(favorito)
        favoritado = False
    else:
        banco.add(Favorito(carro_id=carro_id, usuario_id=usuario.id))
        favoritado = True

    banco.commit()
    return {"favoritado": favoritado, "likes": quantidade_favoritos(banco, carro_id)}
