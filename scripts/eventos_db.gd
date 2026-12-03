extends RefCounted
## Eventos históricos com bônus por tempo limitado (GDD › Desafios e Obstáculos).
## Uma notícia aparece; se o jogador clicar em "Aproveitar" a tempo, o negócio
## `alvo` (ou "todos") rende `mult` vezes mais durante `dur` segundos.
## requer = negócio que precisa estar aberto para o evento poder aparecer.

const LISTA := [
	{"id": "chuva", "titulo": "Inverno chuvoso", "texto": "Com chuva, todo mundo cozinha em casa.",
		"alvo": "botijoes", "mult": 5.0, "dur": 45.0, "requer": "botijoes", "icone": "entrega_botijoes"},
	{"id": "junina", "titulo": "Festa junina", "texto": "Fogueira e comida típica: a revenda não para!",
		"alvo": "revenda", "mult": 4.0, "dur": 45.0, "requer": "revenda", "icone": "revenda_gas_loja"},
	{"id": "estrada", "titulo": "Estrada nova", "texto": "O gás chega mais rápido ao interior do Ceará.",
		"alvo": "distribuidora", "mult": 4.0, "dur": 45.0, "requer": "distribuidora", "icone": "distribuidora_gas"},
	{"id": "natal", "titulo": "Ceia de fim de ano", "texto": "Muita comida no fogão: a frota trabalha dobrado.",
		"alvo": "frota", "mult": 4.0, "dur": 45.0, "requer": "frota", "icone": "frota_engarrafadora"},
	{"id": "copa", "titulo": "Copa do Mundo no rádio", "texto": "A cidade inteira ouve o jogo na Verdes Mares!",
		"alvo": "radio", "mult": 5.0, "dur": 60.0, "requer": "radio", "icone": "radio"},
	{"id": "calor", "titulo": "Dias de calor forte", "texto": "Fortaleza inteira quer água gelada.",
		"alvo": "agua", "mult": 4.0, "dur": 60.0, "requer": "agua", "icone": "agua_mineral"},
	{"id": "feira", "titulo": "Feira de utilidades", "texto": "Os fogões Esmaltec são a atração da feira.",
		"alvo": "esmaltec", "mult": 3.0, "dur": 60.0, "requer": "esmaltec", "icone": "fabrica_fogoes"},
	{"id": "investidores", "titulo": "Visita de investidores", "texto": "Gente importante quer apostar no grupo.",
		"alvo": "todos", "mult": 2.0, "dur": 30.0, "requer": "revenda", "icone": "jornal"},
]
