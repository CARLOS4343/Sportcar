from datetime import datetime, timedelta, timezone
import os

from flask import Flask, jsonify, request
import mysql.connector as mysql
import jwt

servico = Flask("usuarios")

DESCRICAO = "serviço de contas e login de usuários do SportCar"
VERSAO = "1.0"

SERVIDOR_BANCO = os.getenv("SERVIDOR_BANCO", "banco")
USUARIO_BANCO = os.getenv("USUARIO_BANCO", "root")
SENHA_BANCO = os.getenv("SENHA_BANCO", "admin")
NOME_BANCO = os.getenv("NOME_BANCO", "sportcar")

CHAVE_JWT = os.getenv("CHAVE_JWT", "sportcar_chave_de_desenvolvimento")
MINUTOS_TOKEN = int(os.getenv("MINUTOS_TOKEN", "60"))


def get_conexao_bd():
    # buffered=True lê o resultado inteiro, permitindo outra consulta no mesmo cursor.
    return mysql.connect(
        host=SERVIDOR_BANCO,
        user=USUARIO_BANCO,
        password=SENHA_BANCO,
        database=NOME_BANCO,
        buffered=True,
    )


def erro(mensagem, status):
    return jsonify(detail=mensagem), status


def gerar_token(usuario):
    # O nome e o e-mail vão no token para os outros serviços usarem.
    agora = datetime.now(timezone.utc)
    dados = {
        "sub": str(usuario["id"]),
        "nome": usuario["nome"],
        "email": usuario["email"],
        "iat": agora,
        "exp": agora + timedelta(minutes=MINUTOS_TOKEN),
    }
    return jwt.encode(dados, CHAVE_JWT, algorithm="HS256")


def usuario_do_token():
    cabecalho = request.headers.get("Authorization", "")
    if not cabecalho.startswith("Bearer "):
        return None

    try:
        return jwt.decode(cabecalho[7:], CHAVE_JWT, algorithms=["HS256"])
    except jwt.InvalidTokenError:
        return None


def buscar_usuario(campo, valor):
    conexao = get_conexao_bd()
    cursor = conexao.cursor(dictionary=True)
    cursor.execute(f"SELECT id, nome, email FROM usuarios WHERE {campo} = %s", (valor,))
    usuario = cursor.fetchone()
    cursor.close()
    conexao.close()

    return usuario


@servico.after_request
def liberar_acesso(resposta):
    resposta.headers["Access-Control-Allow-Origin"] = "*"
    resposta.headers["Access-Control-Allow-Headers"] = "Authorization, Content-Type"
    resposta.headers["Access-Control-Allow-Methods"] = "GET, POST, DELETE, OPTIONS"
    return resposta


@servico.get("/")
def get_info():
    return jsonify(descricao=DESCRICAO, versao=VERSAO)


# Contas que aparecem no diálogo "Escolha uma conta".
@servico.get("/auth/contas")
def listar_contas():
    conexao = get_conexao_bd()
    cursor = conexao.cursor(dictionary=True)
    cursor.execute("SELECT id, nome, email FROM usuarios ORDER BY nome")
    contas = cursor.fetchall()
    cursor.close()
    conexao.close()

    return jsonify(contas)


# Login pela conta escolhida: devolve o usuário e o token.
@servico.post("/auth/login")
def login():
    dados = request.get_json(silent=True) or {}
    email = str(dados.get("email", "")).strip().lower()

    usuario = buscar_usuario("email", email)
    if usuario is None:
        return erro("Conta não encontrada.", 404)

    return jsonify(
        access_token=gerar_token(usuario),
        token_type="bearer",
        usuario=usuario,
    )


@servico.get("/auth/usuario")
def usuario_atual():
    token = usuario_do_token()
    if token is None:
        return erro("Autenticação necessária.", 401)

    usuario = buscar_usuario("id", int(token["sub"]))
    if usuario is None:
        return erro("Autenticação necessária.", 401)

    return jsonify(usuario)


if __name__ == "__main__":
    servico.run(host="0.0.0.0", debug=True)
