from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session

from dados.banco import obter_banco
from autenticacao.modelos import Usuario
from autenticacao.esquemas import (
    CadastroUsuario,
    LoginUsuario,
    TokenResposta,
    UsuarioResposta
)
from autenticacao.seguranca import (
    gerar_hash_senha,
    verificar_senha,
    criar_token,
    usuario_autenticado
)


router = APIRouter(
    prefix="/auth",
    tags=["Autenticação"]
)


@router.post(
    "/cadastro",
    response_model=UsuarioResposta,
    status_code=status.HTTP_201_CREATED
)
def cadastrar_usuario(
    dados: CadastroUsuario,
    banco: Session = Depends(obter_banco)
):
    existente = banco.query(Usuario).filter(
        Usuario.email == dados.email
    ).first()

    if existente:
        raise HTTPException(
            status_code=409,
            detail="Este e-mail já está cadastrado."
        )

    usuario = Usuario(
        nome=dados.nome,
        email=dados.email,
        senha_hash=gerar_hash_senha(dados.senha)
    )

    banco.add(usuario)
    banco.commit()
    banco.refresh(usuario)

    return usuario


@router.post("/login", response_model=TokenResposta)
def login(
    dados: LoginUsuario,
    banco: Session = Depends(obter_banco)
):
    usuario = banco.query(Usuario).filter(
        Usuario.email == dados.email
    ).first()

    if not usuario or not verificar_senha(
        dados.senha,
        usuario.senha_hash
    ):
        raise HTTPException(
            status_code=401,
            detail="E-mail ou senha incorretos."
        )

    token = criar_token(usuario.id)

    return {
        "access_token": token,
        "token_type": "bearer",
        "usuario": usuario
    }


@router.get("/usuario", response_model=UsuarioResposta)
def obter_usuario_atual(
    usuario: Usuario = Depends(usuario_autenticado)
):
    return usuario