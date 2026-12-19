import os

from flask import Flask, jsonify, request
import mysql.connector as mysql
import jwt

servico = Flask("favoritos")

DESCRICAO = "serviço de favoritos (curtidas) do SportCar"
VERSAO = "1.0"

SERVIDOR_BANCO = os.getenv("SERVIDOR_BANCO", "banco")
USUARIO_BANCO = os.getenv("USUARIO_BANCO", "root")
SENHA_BANCO = os.getenv("SENHA_BANCO", "admin")
NOME_BANCO = os.getenv("NOME_BANCO", "sportcar")

CHAVE_JWT = os.getenv("CHAVE_JWT", "sportcar_chave_de_desenvolvimento")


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


def usuario_do_token():
    cabecalho = request.headers.get("Authorization", "")
    if not cabecalho.startswith("Bearer "):
        return None

    try:
        return jwt.decode(cabecalho[7:], CHAVE_JWT, algorithms=["HS256"])
    except jwt.InvalidTokenError:
        return None


def contar_favoritos(cursor, carro_id):
    cursor.execute("SELECT COUNT(*) AS quantidade FROM favoritos WHERE carro_id = %s", (carro_id,))
    return cursor.fetchone()["quantidade"]


@servico.after_request
def liberar_acesso(resposta):
    resposta.headers["Access-Control-Allow-Origin"] = "*"
    resposta.headers["Access-Control-Allow-Headers"] = "Authorization, Content-Type"
    resposta.headers["Access-Control-Allow-Methods"] = "GET, POST, DELETE, OPTIONS"
    return resposta


@servico.get("/")
def get_info():
    return jsonify(descricao=DESCRICAO, versao=VERSAO)


# Usado pelo serviço de carros para mostrar as curtidas.
@servico.get("/quantidade/<int:carro_id>")
def get_quantidade(carro_id):
    conexao = get_conexao_bd()
    cursor = conexao.cursor(dictionary=True)
    quantidade = contar_favoritos(cursor, carro_id)
    cursor.close()
    conexao.close()

    return jsonify(quantidade=quantidade)


@servico.get("/carros/<int:carro_id>/favorito")
def consultar_favorito(carro_id):
    usuario = usuario_do_token()
    if usuario is None:
        return erro("Autenticação necessária.", 401)

    conexao = get_conexao_bd()
    cursor = conexao.cursor(dictionary=True)
    cursor.execute(
        "SELECT id FROM favoritos WHERE carro_id = %s AND usuario_id = %s",
        (carro_id, int(usuario["sub"])),
    )
    favoritado = cursor.fetchone() is not None
    quantidade = contar_favoritos(cursor, carro_id)
    cursor.close()
    conexao.close()

    return jsonify(favoritado=favoritado, likes=quantidade)


# Favorita ou desfavorita, dependendo do estado atual.
@servico.post("/carros/<int:carro_id>/favorito")
def alternar_favorito(carro_id):
    usuario = usuario_do_token()
    if usuario is None:
        return erro("Autenticação necessária.", 401)

    usuario_id = int(usuario["sub"])

    conexao = get_conexao_bd()
    cursor = conexao.cursor(dictionary=True)
    try:
        cursor.execute("SELECT id FROM carros WHERE id = %s", (carro_id,))
        if cursor.fetchone() is None:
            return erro("Carro não encontrado.", 404)

        cursor.execute(
            "SELECT id FROM favoritos WHERE carro_id = %s AND usuario_id = %s",
            (carro_id, usuario_id),
        )
        favorito = cursor.fetchone()

        if favorito:
            cursor.execute("DELETE FROM favoritos WHERE id = %s", (favorito["id"],))
            favoritado = False
        else:
            cursor.execute(
                "INSERT INTO favoritos (carro_id, usuario_id) VALUES (%s, %s)",
                (carro_id, usuario_id),
            )
            favoritado = True

        conexao.commit()
        quantidade = contar_favoritos(cursor, carro_id)
    except Exception as e:
        conexao.rollback()
        servico.logger.error(e)
        return erro("Não foi possível atualizar o favorito.", 500)
    finally:
        cursor.close()
        conexao.close()

    return jsonify(favoritado=favoritado, likes=quantidade)


if __name__ == "__main__":
    servico.run(host="0.0.0.0", debug=True)
