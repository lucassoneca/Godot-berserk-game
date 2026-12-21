class_name QuestDb
extends RefCounted

## Declarative catalog of Berserk main campaign acts (6) and optional side contracts (8).
## All IDs reference StageDb.STAGES, EnemyDb.ENEMIES, NPC IDs, and LoreDb.CODEX.

const MAIN_ORDER: Array[String] = [
	"mq_01_colina_espadas",
	"mq_02_eco_cranio",
	"mq_03_raizes_astrais",
	"mq_04_santa_se",
	"mq_05_selos_eclipse",
	"mq_06_eclipse_adiado",
]

const SIDE_ORDER: Array[String] = [
	"sq_ninho_serpente",
	"sq_campos_guerra",
	"sq_ferro_mina",
	"sq_ervas_pantano",
	"sq_polvora_forte",
	"sq_lago_sangue",
	"sq_ventos_norte",
	"sq_mar_vermelho",
]

const QUESTS: Dictionary = {
	# ------------------------------------------------------------------ MAIN CAMPAIGN (ACTS I - VI)
	"mq_01_colina_espadas": {
		"id": "mq_01_colina_espadas",
		"kind": "main",
		"act": 1,
		"title": "Ato I: As Lâminas do Falcão",
		"giver": "rickert",
		"turn_in": "rickert",
		"prereq": [],
		"summary": "A Marca do Sacrifício voltou a sangrar violentamente. Rickert teme que os mortos-vivos atraídos pela Marca profanem o Cemitério de Espadas que ele ergueu em memória do Bando do Falcão.",
		"offer_dialogue": "Guts! Eu ergui aquelas espadas na colina por todos que perdemos no Eclipse — Judeau, Pippin, Corkus... Mas desde ontem à noite os mortos se ergueram lá em cima e cães demoníacos rondam a estrada. Por favor, limpe o Cemitério de Espadas antes que profanem o túmulo deles.",
		"progress_dialogue": "O Cemitério de Espadas fica logo a nordeste da ponte, seguindo a estrada principal. Tome cuidado com os cães na neblina, Guts.",
		"complete_dialogue": "Você conseguiu... O vento sobre as espadas finalmente acalmou. Mas ouvi dos viajantes que um cavaleiro coberto de ossos foi visto nas Ruínas do Templo ao sul. Fale com Godo — ele acha que isso tem ligação com o sangue da sua Marca.",
		"objectives": [
			{
				"id": "clear_hill",
				"type": "clear_stage",
				"target": "cemiterio_espadas",
				"count": 1,
				"label": "Conquistar o Cemitério de Espadas",
				"stage_hint": "cemiterio_espadas",
			},
		],
		"rewards": {
			"gold": 120,
			"gear": {
				"name": "Lâmina do Falcão Renegado",
				"slot": "weapon",
				"rarity": "incomum",
				"atk": 32,
				"def": 0,
				"crit": 10,
				"price": 190,
				"icon": "res://assets/icons/espada_ferro.png",
				"desc": "Forjada por Rickert em homenagem aos companheiros caídos do Bando do Falcão.",
			},
			"lore": ["cronica_bando_falcao"],
		},
	},

	"mq_02_eco_cranio": {
		"id": "mq_02_eco_cranio",
		"kind": "main",
		"act": 2,
		"title": "Ato II: O Arauto da Causalidade",
		"giver": "godo",
		"turn_in": "godo",
		"prereq": ["mq_01_colina_espadas"],
		"summary": "Godo ouviu falar de um cavaleiro esquelético que aguarda nas Ruínas do Templo Antigo. É o mesmo ser que arrancou Guts e Casca do Eclipse — e ele traz um aviso sobre o que se aproxima.",
		"offer_dialogue": "Sua Marca sangrou até manchar o cabo da espada, garoto. Um cavaleiro de ossos apareceu nas Ruínas do Templo Antigo — dizem que ele testa quem sobreviveu ao Eclipse. Vá até lá, encare o que ele tem a dizer e descubra por que os Apóstolos estão se reunindo outra vez.",
		"progress_dialogue": "As Ruínas do Templo Antigo ficam a sudeste daqui. É uma dungeon fechada: leve pólvora, virotes e cabeça fria.",
		"complete_dialogue": "Então o Cavaleiro do Crânio confirmou... A corrente da causalidade está puxando os Apóstolos para um novo ritual no sul de Midland. Se esse Eclipse acontecer, nem as águas da Caverna dos Elfos vão segurar a barreira ao redor da Casca. Vá falar com a Erica — ela sentiu o ar da floresta mudar.",
		"objectives": [
			{
				"id": "clear_temple",
				"type": "clear_stage",
				"target": "ruinas_templo",
				"count": 1,
				"label": "Vencer as Ruínas do Templo Antigo e encarar o Cavaleiro do Crânio",
				"stage_hint": "ruinas_templo",
			},
		],
		"rewards": {
			"gold": 220,
			"gear": {
				"name": "Braço de Ferro Temperado",
				"slot": "armor",
				"rarity": "raro",
				"atk": 5,
				"def": 18,
				"crit": 5,
				"price": 260,
				"icon": "res://assets/icons/braco_ferro.png",
				"desc": "Placas magnéticas rebatidas na forja de Godo para resistir a golpes astrais.",
			},
			"lore": ["cronica_causalidade", "char_cranio"],
		},
	},

	"mq_03_raizes_astrais": {
		"id": "mq_03_raizes_astrais",
		"kind": "main",
		"act": 3,
		"title": "Ato III: Sob a Árvore Espiral",
		"giver": "erica",
		"turn_in": "erica",
		"prereq": ["mq_02_eco_cranio"],
		"summary": "Os pesadelos de Casca pioraram com a perturbação do plano astral. Erica pede que Guts abra caminho pela Árvore Espiral do Mundo e pelo Bosque das Bruxas para conter a fenda espiritual.",
		"offer_dialogue": "Guts, a Casca quase não dormiu esta noite... Ela olha para o leste e treme o tempo todo. O Puck disse que a névoa sob a Árvore Espiral e o Bosque das Bruxas está rachando o limite entre os mundos. Se você expulsar as criaturas de lá, a barreira da caverna vai resistir!",
		"progress_dialogue": "A Árvore Espiral do Mundo e o Bosque das Bruxas ficam seguindo adiante do Cemitério de Espadas. Cuidado com as bruxas e seus fogos-fátuos!",
		"complete_dialogue": "Obrigada, Guts! O ar na caverna já ficou mais leve e a Casca conseguiu descansar um pouco. Mas vimos colunas de fumaça negra vindo do leste — Godo disse que a Santa Sé incendiou uma aldeia inteira caçando 'hereges'.",
		"objectives": [
			{
				"id": "clear_spiral",
				"type": "clear_stage",
				"target": "arvore_espiral",
				"count": 1,
				"label": "Conquistar a Árvore Espiral do Mundo",
				"stage_hint": "arvore_espiral",
			},
			{
				"id": "clear_witches",
				"type": "clear_stage",
				"target": "bosque_bruxas",
				"count": 1,
				"label": "Conquistar o Bosque das Bruxas",
				"stage_hint": "bosque_bruxas",
			},
		],
		"rewards": {
			"gold": 280,
			"crossbow_ammo": 18,
			"full_restore": true,
			"lore": ["cronica_plano_astral"],
		},
	},

	"mq_04_santa_se": {
		"id": "mq_04_santa_se",
		"kind": "main",
		"act": 4,
		"title": "Ato IV: Fogo e Condenação",
		"giver": "godo",
		"turn_in": "godo",
		"prereq": ["mq_03_raizes_astrais"],
		"summary": "Fanáticos da Santa Sé marcham do norte incendiando aldeias em nome da fé, sem perceber que o Grão-Inquisidor na Torre da Condenação alimenta a própria escuridão que jura combater.",
		"offer_dialogue": "Os cães da Santa Sé estão queimando vivos os refugiados na Aldeia Destruída e arrastando sobreviventes para a Torre da Condenação. Esse Grão-Inquisidor fede a Apóstolo sob a batina. Corte o fanatismo pela raiz antes que a marcha deles chegue ao nosso vale.",
		"progress_dialogue": "A Aldeia Destruída fica além do Bosque das Bruxas; a Torre da Condenação ergue-se ao norte, além do Lago de Sangue. Não dê trégua ao fogo sagrado.",
		"complete_dialogue": "A Torre silenciou... e mesmo assim o sangue não para de chamar pelo sul. Quando eu olho para você hoje, Guts, lembro do dia em que partiu só por ódio. Não deixe essa espada virar sua única razão de viver. Fale com Rickert — ele mapeou os selos que bloqueiam o Vale dos Apóstolos.",
		"objectives": [
			{
				"id": "clear_village",
				"type": "clear_stage",
				"target": "aldeia_destruida",
				"count": 1,
				"label": "Libertar a Aldeia Destruída",
				"stage_hint": "aldeia_destruida",
			},
			{
				"id": "clear_tower",
				"type": "clear_stage",
				"target": "torre_condenacao",
				"count": 1,
				"label": "Derrotar o Grão-Inquisidor na Torre da Condenação",
				"stage_hint": "torre_condenacao",
			},
		],
		"rewards": {
			"gold": 400,
			"gear": {
				"name": "Manto do Espadachim Temperado",
				"slot": "armor",
				"rarity": "raro",
				"atk": 6,
				"def": 24,
				"crit": 8,
				"price": 340,
				"icon": "res://assets/icons/icon_capa_rasgada.png",
				"desc": "Capa negra reforçada contra o fogo da Inquisição e as chamas astrais.",
			},
			"lore": ["cronica_santa_se"],
		},
	},

	"mq_05_selos_eclipse": {
		"id": "mq_05_selos_eclipse",
		"kind": "main",
		"act": 5,
		"title": "Ato V: Os Selos de Sangue",
		"giver": "rickert",
		"turn_in": "rickert",
		"prereq": ["mq_04_santa_se"],
		"summary": "O Vale dos Apóstolos, no extremo sudeste de Midland, está selado pela energia de três fortalezas profanas. Guts precisa vencer 3 dungeons distintas para despedaçar o selo.",
		"offer_dialogue": "Marquei tudo no mapa de Midland, Guts! As passagens para o Vale dos Apóstolos são mantidas fechadas pelos senhores das dungeons espalhadas pelo reino. Se você conquistar 3 dungeons distintas, a barreira de sangue cai e o caminho até o Apóstolo da Noite se abre!",
		"progress_dialogue": "Qualquer dungeon conquistada conta para quebrar o selo — Vale das Cavernas, Ruínas do Templo, Mina de Ferro, Torre da Condenação, Castelo de Windham ou Praia do Eclipse.",
		"complete_dialogue": "Os três selos foram despedaçados! Pegue este canhão e toda a pólvora que consegui carregar. O Vale dos Apóstolos finalmente está aberto no sudeste... Fale com o Godo antes de partir para o confronto final.",
		"objectives": [
			{
				"id": "break_seals",
				"type": "clear_dungeons",
				"target": "",
				"count": 3,
				"label": "Quebrar os 3 Selos do Eclipse (vencer 3 dungeons)",
				"stage_hint": "castelo_windham",
			},
		],
		"rewards": {
			"gold": 450,
			"cannon_ammo": 8,
			"crossbow_ammo": 30,
			"gear": {
				"name": "Canhão de Fogo Negro de Rickert",
				"slot": "ranged",
				"rarity": "raro",
				"atk": 28,
				"def": 0,
				"crit": 12,
				"price": 360,
				"icon": "res://assets/icons/canhao_fogo_negro.png",
				"desc": "Calibrado por Rickert especialmente para atravessar a carapaça dos Apóstolos maiores.",
			},
			"lore": ["cronica_behelits"],
		},
	},

	"mq_06_eclipse_adiado": {
		"id": "mq_06_eclipse_adiado",
		"kind": "main",
		"act": 6,
		"title": "Ato VI: Contra a Causalidade",
		"giver": "godo",
		"turn_in": "casca",
		"prereq": ["mq_05_selos_eclipse"],
		"summary": "No Vale dos Apóstolos, o Apóstolo da Noite prepara o altar para um novo Eclipse. Derrote o senhor do abismo e retorne à Caverna dos Elfos para ficar ao lado de Casca.",
		"offer_dialogue": "Chegou a hora, Guts. Lá no fundo do Vale dos Apóstolos, o Apóstolo da Noite ergue o altar de carne e lava para invocar outro Eclipse. Leve a Matadora de Dragões, parta aquele demônio ao meio — e quando terminar, volte inteiro para a Casca. Nunca se esqueça de quem você está protegendo.",
		"progress_dialogue": "O Vale dos Apóstolos fica no extremo sudeste, acessível pelo Pântano das Sombras ou pela Praia do Eclipse. Volte vivo para a Casca.",
		"complete_dialogue": "O sangue na Marca enfim estancou... Casca segura a barra da sua capa por um breve instante, sem recuar, enquanto a luz fria da Caverna dos Elfos envolve vocês dois. O Eclipse foi adiado — e hoje, o Lutador venceu a causalidade.",
		"objectives": [
			{
				"id": "defeat_night",
				"type": "clear_stage",
				"target": "vale_apostolos",
				"count": 1,
				"label": "Derrotar o Apóstolo da Noite no Vale dos Apóstolos",
				"stage_hint": "vale_apostolos",
			},
		],
		"rewards": {
			"gold": 600,
			"full_restore": true,
			"gear": {
				"name": "Matadora de Dragões — Aço Astral",
				"slot": "weapon",
				"rarity": "lendario",
				"atk": 60,
				"def": 6,
				"crit": 18,
				"price": 720,
				"icon": "res://assets/icons/matadora_dragoes.png",
				"desc": "Banhada no sangue de centenas de demônios, a lâmina de Godo agora rasga carne e alma no plano astral.",
			},
			"lore": ["cronica_epilogo"],
			"unlocks_epilogue": true,
		},
	},

	# ------------------------------------------------------------------ SIDE CONTRACTS (8)
	"sq_ninho_serpente": {
		"id": "sq_ninho_serpente",
		"kind": "side",
		"act": 0,
		"title": "O Ninho sob a Montanha",
		"giver": "erica",
		"turn_in": "erica",
		"prereq": [],
		"summary": "O veneno do Apóstolo Serpente nas galerias do Vale das Cavernas ameaça contaminar as nascentes que alimentam a Caverna dos Elfos.",
		"offer_dialogue": "Guts, a água que desce do Vale das Cavernas chegou turva hoje! O Godo disse que um Apóstolo com corpo de serpente fez ninho nas galerias ao norte daqui. Se o veneno chegar às nascentes da caverna, a Casca não vai ficar segura...",
		"progress_dialogue": "O Vale das Cavernas fica logo a noroeste, pela estrada que sai da Casa do Ferreiro.",
		"complete_dialogue": "As nascentes já voltaram a correr limpas! Preparei um pouco de Pó de Elfo e ervas quentes para os seus ferimentos, Guts.",
		"objectives": [
			{
				"id": "clear_caves",
				"type": "clear_stage",
				"target": "vale_cavernas",
				"count": 1,
				"label": "Vencer o Vale das Cavernas (Apóstolo Serpente)",
				"stage_hint": "vale_cavernas",
			},
		],
		"rewards": {
			"gold": 160,
			"full_restore": true,
			"lore": ["cronica_caverna_elfos"],
		},
	},

	"sq_campos_guerra": {
		"id": "sq_campos_guerra",
		"kind": "side",
		"act": 0,
		"title": "Ecos dos Cem Anos",
		"giver": "rickert",
		"turn_in": "rickert",
		"prereq": ["mq_01_colina_espadas"],
		"summary": "Nos Campos de Batalha da Guerra dos Cem Anos, um Apóstolo Centauro lidera cadáveres de antigos soldados de Midland e Chuder.",
		"offer_dialogue": "Guts, lembra daqueles campos onde lutamos por Midland durante a Guerra dos Cem Anos? Os mortos voltaram a marchar sob o comando de um Apóstolo Centauro. Se você acabar com ele, consigo recuperar aço bom e peças para a sua besta!",
		"progress_dialogue": "Os Campos de Batalha ficam a noroeste do Cemitério de Espadas.",
		"complete_dialogue": "Incrível — o campo enfim descansou. Com o metal que recolhi das carroças quebradas, montei esta balista especial para você!",
		"objectives": [
			{
				"id": "clear_battlefields",
				"type": "clear_stage",
				"target": "campos_batalha",
				"count": 1,
				"label": "Conquistar os Campos de Batalha",
				"stage_hint": "campos_batalha",
			},
		],
		"rewards": {
			"gold": 180,
			"crossbow_ammo": 20,
			"gear": {
				"name": "Balista de Estilhas do Falcão",
				"slot": "ranged",
				"rarity": "incomum",
				"atk": 18,
				"def": 0,
				"crit": 9,
				"price": 175,
				"icon": "res://assets/icons/balista_estilhas.png",
				"desc": "Dispara virotes serrilhados forjados a partir de sucata da Guerra dos Cem Anos.",
			},
		},
	},

	"sq_ferro_mina": {
		"id": "sq_ferro_mina",
		"kind": "side",
		"act": 0,
		"title": "Minério Negro de Godo",
		"giver": "godo",
		"turn_in": "godo",
		"prereq": ["mq_01_colina_espadas"],
		"summary": "Os melhores veios de ferro de Godo ficam na Mina Abandonada, hoje dominada pelo brutal Apóstolo Executor.",
		"offer_dialogue": "Minha forja está ficando sem minério denso o bastante para afiar a Matadora de Dragões. O melhor ferro fica na Mina Abandonada ao norte dos Campos de Batalha, mas um Apóstolo Executor transformou os túneis em matadouro. Limpe a mina e eu forjo uma lâmina digna de você.",
		"progress_dialogue": "A Mina de Ferro Abandonada é uma dungeon ao oeste dos Campos de Batalha. Não subestime o machado daquele carrasco.",
		"complete_dialogue": "Hmph! Esse sim é ferro de verdade, pesado como o próprio destino. Pegue esta lâmina temperada na minha melhor bigorna.",
		"objectives": [
			{
				"id": "clear_mine",
				"type": "clear_stage",
				"target": "mina_ferro",
				"count": 1,
				"label": "Limpar a Mina de Ferro Abandonada (Apóstolo Executor)",
				"stage_hint": "mina_ferro",
			},
		],
		"rewards": {
			"gold": 240,
			"gear": {
				"name": "Matadora Reforjada na Bigorna",
				"slot": "weapon",
				"rarity": "raro",
				"atk": 41,
				"def": 2,
				"crit": 11,
				"price": 320,
				"icon": "res://assets/icons/matadora_dragoes.png",
				"desc": "Fio reconstruído por Godo com minério negro puro das galerias profundas.",
			},
		},
	},

	"sq_ervas_pantano": {
		"id": "sq_ervas_pantano",
		"kind": "side",
		"act": 0,
		"title": "Raízes contra Pesadelos",
		"giver": "erica",
		"turn_in": "erica",
		"prereq": ["mq_02_eco_cranio"],
		"summary": "As raízes de lótus-cinza que acalmam os pesadelos de Casca só brotam no Pântano das Sombras.",
		"offer_dialogue": "As ervas daqui do vale já não bastam para afastar os terrores noturnos da Casca. No Pântano das Sombras crescem raízes amargas que acalmam até a febre da Marca... Você consegue limpar a passagem até lá, Guts?",
		"progress_dialogue": "O Pântano das Sombras fica a leste das Ruínas do Templo. A água pesada de lá prende os pés, então cuidado ao rolar!",
		"complete_dialogue": "Você trouxe as raízes intactas! Já vou preparar a infusão para a Casca — e guarde este ouro e estas cargas que o Rickert deixou aqui para você.",
		"objectives": [
			{
				"id": "clear_swamp",
				"type": "clear_stage",
				"target": "pantano_sombras",
				"count": 1,
				"label": "Conquistar o Pântano das Sombras",
				"stage_hint": "pantano_sombras",
			},
		],
		"rewards": {
			"gold": 210,
			"cannon_ammo": 4,
			"full_restore": true,
		},
	},

	"sq_polvora_forte": {
		"id": "sq_polvora_forte",
		"kind": "side",
		"act": 0,
		"title": "Pedágio de Ferro",
		"giver": "rickert",
		"turn_in": "rickert",
		"prereq": ["mq_02_eco_cranio"],
		"summary": "Desertores liderados pelo Esgrimista do Vento saquearam um carregamento de pólvora negra e o levaram para o Forte dos Mercenários.",
		"offer_dialogue": "Um bando de desertores roubou os barris de pólvora que encomendei de Windham e se trancou no Forte dos Mercenários! Dizem que o líder deles, o Esgrimista do Vento, atravessa armaduras num piscar de olhos. Recupere o forte e eu atualizo o seu arsenal!",
		"progress_dialogue": "O Forte dos Mercenários fica a nordeste da Árvore Espiral do Mundo.",
		"complete_dialogue": "Pólvora seca e de primeira qualidade! Toma aqui munição farta e um canhão duplo que eu estava testando na bancada.",
		"objectives": [
			{
				"id": "clear_fort",
				"type": "clear_stage",
				"target": "forte_mercenarios",
				"count": 1,
				"label": "Conquistar o Forte dos Mercenários",
				"stage_hint": "forte_mercenarios",
			},
		],
		"rewards": {
			"gold": 250,
			"cannon_ammo": 6,
			"crossbow_ammo": 24,
			"gear": {
				"name": "Canhão Duplo de Cerco",
				"slot": "ranged",
				"rarity": "raro",
				"atk": 25,
				"def": 0,
				"crit": 10,
				"price": 290,
				"icon": "res://assets/icons/canhao_duplo.png",
				"desc": "Prótese reforçada por Rickert com pólvora negra de alta pressão.",
			},
		},
	},

	"sq_lago_sangue": {
		"id": "sq_lago_sangue",
		"kind": "side",
		"act": 0,
		"title": "O Peso do Ódio",
		"giver": "godo",
		"turn_in": "godo",
		"prereq": ["mq_03_raizes_astrais"],
		"summary": "O Lago de Sangue transborda ressentimento de um exército inteiro massacrado — um espelho sombrio da Fera Interior que rói a mente de Guts.",
		"offer_dialogue": "O Lago de Sangue ao norte da Árvore Espiral atrai todo tipo de carniça... e desperta o pior dentro de quem carrega ódio no peito. Atravesse aquele lugar sem se perder para a Fera Interior, Guts. Mostre que é você quem segura a espada — e não o contrário.",
		"progress_dialogue": "Conquiste o Lago de Sangue e abata as criaturas que se alimentam daquela carnificina.",
		"complete_dialogue": "O ódio é um lugar para onde o homem corre quando não aguenta encarar a tristeza... Mas hoje você voltou de olhos abertos. Guarde essa lição melhor do que qualquer ouro.",
		"objectives": [
			{
				"id": "clear_lake",
				"type": "clear_stage",
				"target": "lago_sangue",
				"count": 1,
				"label": "Conquistar o Lago de Sangue",
				"stage_hint": "lago_sangue",
			},
			{
				"id": "slay_midland",
				"type": "kill_any",
				"target": "",
				"count": 12,
				"label": "Abater 12 inimigos em Midland",
				"stage_hint": "lago_sangue",
			},
		],
		"rewards": {
			"gold": 300,
			"lore": ["cronica_fera_interior"],
		},
	},

	"sq_ventos_norte": {
		"id": "sq_ventos_norte",
		"kind": "side",
		"act": 0,
		"title": "Caçada na Nevasca",
		"giver": "erica",
		"turn_in": "erica",
		"prereq": ["mq_03_raizes_astrais"],
		"summary": "Alcateias esqueléticas descem das Montanhas do Vento com as nevascas do norte, cercando as rotas de refugiados.",
		"offer_dialogue": "Os viajantes que fugiram da capital disseram que as Montanhas do Vento foram tomadas por cães feitos de osso e gelo. Ninguém mais consegue passar pelo norte! Se você abrir a trilha de lá, talvez mais famílias escapem dos demônios.",
		"progress_dialogue": "As Montanhas do Vento ficam a noroeste do Lago de Sangue. O vento cortante empurra quem fica parado.",
		"complete_dialogue": "Você salvou a rota do norte! Encontramos este manto pesado de pele e ferro nas carroças abandonadas — vai servir bem contra o frio e contra as garras.",
		"objectives": [
			{
				"id": "clear_mountains",
				"type": "clear_stage",
				"target": "montanhas_vento",
				"count": 1,
				"label": "Conquistar as Montanhas do Vento",
				"stage_hint": "montanhas_vento",
			},
		],
		"rewards": {
			"gold": 290,
			"gear": {
				"name": "Manto Gélido do Norte",
				"slot": "armor",
				"rarity": "raro",
				"atk": 4,
				"def": 22,
				"crit": 6,
				"price": 300,
				"icon": "res://assets/icons/icon_capa_rasgada.png",
				"desc": "Forrado com couro grosso das montanhas e placas de aço temperado no frio.",
			},
		},
	},

	"sq_mar_vermelho": {
		"id": "sq_mar_vermelho",
		"kind": "side",
		"act": 0,
		"title": "Maré do Eclipse",
		"giver": "godo",
		"turn_in": "godo",
		"prereq": ["mq_04_santa_se"],
		"summary": "Dois dos maiores Apóstolos de Midland — O Conde em Windham e o Apóstolo Titã na Praia do Eclipse — sustentam a maré demoníaca que cerca o reino.",
		"offer_dialogue": "Dois monstros antigos estão engordando enquanto o reino apodrece: O Conde tomou o Castelo de Windham como seu salão de banquete, e o Apóstolo Titã pisa a areia negra da Praia do Eclipse. Derrube ambos, e eu entrego a última lâmina negra que forjei na minha vida.",
		"progress_dialogue": "O Castelo de Windham fica a nordeste do Forte dos Mercenários; a Praia do Eclipse fica na costa sudeste, além do Pântano ou do Porto de Vritanis.",
		"complete_dialogue": "Nem o Conde nem o Titã resistiram... Minha mão já não aguenta o martelo como antes, garoto, mas esta Lâmina do Eclipse foi feita para atravessar a noite inteira. Use-a bem.",
		"objectives": [
			{
				"id": "clear_windham",
				"type": "clear_stage",
				"target": "castelo_windham",
				"count": 1,
				"label": "Derrotar O Conde no Castelo de Windham",
				"stage_hint": "castelo_windham",
			},
			{
				"id": "clear_beach",
				"type": "clear_stage",
				"target": "praia_eclipse",
				"count": 1,
				"label": "Derrotar o Apóstolo Titã na Praia do Eclipse",
				"stage_hint": "praia_eclipse",
			},
		],
		"rewards": {
			"gold": 550,
			"gear": {
				"name": "Lâmina do Eclipse Forjada",
				"slot": "weapon",
				"rarity": "lendario",
				"atk": 52,
				"def": 4,
				"crit": 15,
				"price": 620,
				"icon": "res://assets/icons/lamina_eclipse.png",
				"desc": "Obra derradeira da forja de Godo: aço negro gravado contra os senhores do abismo.",
			},
			"lore": ["cronica_apostolos"],
		},
	},
}

static func all_ids() -> Array[String]:
	var out: Array[String] = []
	out.append_array(MAIN_ORDER)
	out.append_array(SIDE_ORDER)
	return out

static func get_quest(id: String) -> Dictionary:
	return QUESTS.get(id, {})

static func npc_display_name(npc_id: String) -> String:
	match npc_id:
		"godo":
			return "Godo"
		"rickert":
			return "Rickert"
		"erica":
			return "Erica"
		"casca":
			return "Casca"
		"puck":
			return "Puck"
		_:
			return npc_id.capitalize()
