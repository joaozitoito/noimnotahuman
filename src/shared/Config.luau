-- Todos os números ajustáveis do jogo ficam aqui.
return {
	-- posições no mapa (studs). A casa fica em Z > 0; a trilha vai pra Z negativo.
	MARCA = Vector3.new(0, 3, -9), -- onde o visitante para na frente da janela
	FILA_INICIO_Z = -22, -- 1º lugar da fila
	FILA_ESPACO = 7, -- distância entre os lugares
	FILA_VISIVEL = 4, -- quantos ficam parados na trilha (pré-carregados)
	SURGE_Z = -110, -- de onde os novos vêm andando, lá no fundo
	PORTA = Vector3.new(16, 3, -4), -- pra onde o aprovado anda (sai de cena à direita)

	-- tempos do ciclo (segundos), seção 3 do documento
	VELOCIDADE = 11,
	TEMPO_INSPECAO = 2.3,
	TEMPO_ROLETA = 1.5,
	TEMPO_VEREDITO = 2,

	-- reprovado voando
	FORCA_VOO = Vector3.new(15, 95, -70), -- pra cima, pouco pro lado (a tela 9:16 é estreita) e pra trás (quintal)
	SUMIR_DEPOIS = 3,

	CHANCE_BASE = 0.5, -- placeholder até o Evaluator (preço + anomalias)

	-- fila vazia: andarilhos (UserIds conhecidos); falhou carregar = avatar padrão
	ANDARILHOS = { 1, 156, 261, 3, 16 },
}
