# Testes dos serviços do SportCar. Rodar com os containers no ar:
#   python3 testes/testes.py

import json
import unittest
import urllib.error
import urllib.request

CARROS_URL = "http://localhost:6001"
COMENTARIOS_URL = "http://localhost:6002"
FAVORITOS_URL = "http://localhost:6003"
ARQUIVOS_URL = "http://localhost:6005"
USUARIOS_URL = "http://localhost:6006"

EMAIL_TESTE = "ana@sportcar.com"


def acessar(url, metodo="GET", dados=None, token=None):
    cabecalhos = {"Content-Type": "application/json"}
    if token:
        cabecalhos["Authorization"] = f"Bearer {token}"

    corpo = json.dumps(dados).encode("utf-8") if dados is not None else None
    requisicao = urllib.request.Request(url, data=corpo, headers=cabecalhos, method=metodo)

    try:
        with urllib.request.urlopen(requisicao) as resposta:
            return resposta.status, json.loads(resposta.read().decode("utf-8") or "null")
    except urllib.error.HTTPError as e:
        return e.code, json.loads(e.read().decode("utf-8") or "null")


def fazer_login():
    _, dados = acessar(f"{USUARIOS_URL}/auth/login", "POST", {"email": EMAIL_TESTE})
    return dados["access_token"]


class TesteCarros(unittest.TestCase):

    def testar_01_lazy_loading(self):
        status, dados = acessar(f"{CARROS_URL}/carros?ultimo_id=0&limite=3")
        self.assertEqual(status, 200)
        self.assertEqual(len(dados["carros"]), 3)
        self.assertTrue(dados["tem_mais"])

        status, dados = acessar(f"{CARROS_URL}/carros?ultimo_id={dados['ultimo_id']}&limite=3")
        self.assertEqual(status, 200)
        self.assertEqual(len(dados["carros"]), 2)
        self.assertFalse(dados["tem_mais"])

    def testar_02_filtragem(self):
        status, dados = acessar(f"{CARROS_URL}/carros?busca=audi")
        self.assertEqual(status, 200)
        self.assertEqual(len(dados["carros"]), 2)

    def testar_03_detalhes_publicos(self):
        status, dados = acessar(f"{CARROS_URL}/carros/1")
        self.assertEqual(status, 200)
        self.assertNotIn("potencia", dados["product"])

    def testar_04_detalhes_tecnicos(self):
        status, _ = acessar(f"{CARROS_URL}/carros/1/detalhes-tecnicos")
        self.assertEqual(status, 401)

        status, dados = acessar(f"{CARROS_URL}/carros/1/detalhes-tecnicos", token=fazer_login())
        self.assertEqual(status, 200)
        self.assertIn("potencia", dados["product"])


class TesteUsuarios(unittest.TestCase):

    def testar_01_contas(self):
        status, contas = acessar(f"{USUARIOS_URL}/auth/contas")
        self.assertEqual(status, 200)
        self.assertIn(EMAIL_TESTE, [conta["email"] for conta in contas])

    def testar_02_login(self):
        status, _ = acessar(f"{USUARIOS_URL}/auth/login", "POST", {"email": "ninguem@sportcar.com"})
        self.assertEqual(status, 404)

        status, dados = acessar(f"{USUARIOS_URL}/auth/usuario", token=fazer_login())
        self.assertEqual(status, 200)
        self.assertEqual(dados["email"], EMAIL_TESTE)


class TesteComentarios(unittest.TestCase):

    def testar_01_adicionar_e_remover(self):
        token = fazer_login()

        status, comentario = acessar(f"{COMENTARIOS_URL}/carros/1/comentarios", "POST", {"conteudo": "Comentário de teste"}, token)
        self.assertEqual(status, 201)

        # O mais novo vem primeiro na primeira página.
        status, pagina = acessar(f"{COMENTARIOS_URL}/carros/1/comentarios?ultimo_id=0&limite=5")
        self.assertEqual(status, 200)
        self.assertEqual(pagina["comentarios"][0]["_id"], comentario["_id"])

        status, _ = acessar(f"{COMENTARIOS_URL}/comentarios/{comentario['_id']}", "DELETE", token=token)
        self.assertEqual(status, 200)


    def testar_02_lazy_loading(self):
        token = fazer_login()
        criados = [
            acessar(f"{COMENTARIOS_URL}/carros/3/comentarios", "POST", {"conteudo": f"Teste {i}"}, token)[1]["_id"]
            for i in range(3)
        ]

        status, pagina1 = acessar(f"{COMENTARIOS_URL}/carros/3/comentarios?ultimo_id=0&limite=2")
        self.assertEqual(status, 200)
        self.assertEqual(len(pagina1["comentarios"]), 2)
        self.assertTrue(pagina1["tem_mais"])

        status, pagina2 = acessar(f"{COMENTARIOS_URL}/carros/3/comentarios?ultimo_id={pagina1['ultimo_id']}&limite=2")
        self.assertEqual(status, 200)
        self.assertGreaterEqual(len(pagina2["comentarios"]), 1)

        for comentario_id in criados:
            acessar(f"{COMENTARIOS_URL}/comentarios/{comentario_id}", "DELETE", token=token)


class TesteFavoritos(unittest.TestCase):

    def testar_01_favoritar_e_desfavoritar(self):
        token = fazer_login()

        status, antes = acessar(f"{FAVORITOS_URL}/carros/2/favorito", token=token)
        self.assertEqual(status, 200)

        status, depois = acessar(f"{FAVORITOS_URL}/carros/2/favorito", "POST", {}, token)
        self.assertEqual(status, 200)
        self.assertNotEqual(antes["favoritado"], depois["favoritado"])

        # Volta ao estado inicial.
        acessar(f"{FAVORITOS_URL}/carros/2/favorito", "POST", {}, token)


class TesteArquivos(unittest.TestCase):

    def testar_01_imagem(self):
        with urllib.request.urlopen(f"{ARQUIVOS_URL}/rolls_boat_tail_1.jpg") as resposta:
            self.assertEqual(resposta.status, 200)


if __name__ == "__main__":
    unittest.main()
