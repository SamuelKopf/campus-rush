extends RefCounted
## Heap mínimo (fila de prioridade) em array. Cada item é [chave, valor];
## o topo é sempre o item de MENOR chave. Inserir e remover custam O(log n).
## Usado para agendar o fim dos ciclos de produção: a chave é o instante em
## que o ciclo termina e o valor é o id do negócio.

var _a: Array = []


func tamanho() -> int:
	return _a.size()


func vazio() -> bool:
	return _a.is_empty()


func limpar() -> void:
	_a.clear()


func chave_topo() -> float:
	return _a[0][0]


func valor_topo() -> Variant:
	return _a[0][1]


func inserir(chave: float, valor: Variant) -> void:
	_a.append([chave, valor])
	var i := _a.size() - 1
	# sobe enquanto for menor que o pai
	while i > 0:
		var pai := (i - 1) >> 1
		if _a[pai][0] <= _a[i][0]:
			break
		_trocar(i, pai)
		i = pai


## Remove o topo e devolve o valor dele.
func remover_topo() -> Variant:
	var topo = _a[0][1]
	var ultimo = _a.pop_back()
	if not _a.is_empty():
		_a[0] = ultimo
		_descer(0)
	return topo


func _descer(i: int) -> void:
	var n := _a.size()
	while true:
		var menor := i
		var e := 2 * i + 1
		var d := 2 * i + 2
		if e < n and _a[e][0] < _a[menor][0]:
			menor = e
		if d < n and _a[d][0] < _a[menor][0]:
			menor = d
		if menor == i:
			return
		_trocar(i, menor)
		i = menor


func _trocar(i: int, j: int) -> void:
	var t = _a[i]
	_a[i] = _a[j]
	_a[j] = t
