class_name LoreDb
extends RefCounted

## Berserk narrative database: pre-Eclipse & Eclipse opening slideshow, Epilogue slideshow,
## evolving NPC dialogues, region whispers, boss entrance quotes, and the full Codex of Midland.

const PROLOGUE_SLIDES: Array[Dictionary] = [
	{
		"art": "golden_age",
		"era": "PRÓLOGO  •  A ERA DE OURO",
		"title": "O BANDO DO FALCÃO",
		"body": "Antes da escuridão engolir Midland, Guts conheceu algo raro para um mercenário nascido sob uma forca: companheiros. Ao lado de Griffith, o Falcão Branco, e de Casca, o Bando do Falcão virou a maré da Guerra dos Cem Anos e transformou órfãos e desertores em heróis de um reino inteiro.",
		"quote": "\"Naquela época, empunhar a espada lado a lado bastava para afastar a noite.\"",
		"accent": Color(0.95, 0.78, 0.40),
	},
	{
		"art": "fall_of_hawk",
		"era": "PRÓLOGO  •  A RUPTURA",
		"title": "A QUEDA DO FALCÃO BRANCO",
		"body": "Em busca de seu próprio propósito, Guts deixou o bando sob a neve. Sem ele, o sonho de Griffith ruiu numa única noite — arrastado para a Torre do Renascimento em Windham e torturado durante um ano inteiro. Quando Guts e Casca retornaram para resgatá-lo, encontraram apenas a casca quebrada do homem que um dia apontou para o castelo.",
		"quote": "\"Um sonho que esmaga tudo à sua volta exige um preço que ninguém suporta pagar.\"",
		"accent": Color(0.58, 0.72, 0.88),
	},
	{
		"art": "eclipse_crimson",
		"era": "PRÓLOGO  •  O ECLIPSE",
		"title": "O BEHELIT CARMESIM",
		"body": "À beira de um lago parado, o Ovo do Rei despertou chorando lágrimas de sangue. O sol foi devorado pela lua negra, rostos petrificados brotaram do horizonte e uma mão colossal ergueu-se das águas. Diante da Mão de Deus, Griffith olhou para os que o amavam e pronunciou as palavras que condenaram o mundo: \"Eu sacrifico.\"",
		"quote": "\"No instante em que o sol morreu, nasceram os monstros — e o Falcão ganhou asas negras.\"",
		"accent": Color(0.96, 0.24, 0.22),
	},
	{
		"art": "brand_and_escape",
		"era": "PRÓLOGO  •  O SACRIFÍCIO",
		"title": "A MARCA E A SOBREVIVÊNCIA",
		"body": "A Marca do Sacrifício ardeu na carne de cada membro do Bando do Falcão enquanto hordas de Apóstolos fechavam o cerco. Para tentar alcançar Casca, Guts perdeu o olho direito e decepou o próprio braço esquerdo. Apenas a investida súbita do Cavaleiro do Crânio rasgou a tempestade astral e arrancou os dois sobreviventes do abismo.",
		"quote": "\"Marcados para a morte, condenados a atrair demônios por toda a eternidade.\"",
		"accent": Color(0.90, 0.16, 0.24),
	},
	{
		"art": "godo_valley",
		"era": "PRESENTE  •  O VALE DE GODO",
		"title": "O ESPADACHIM NEGRO",
		"body": "Casca hoje descansa — com a mente estilhaçada — no fundo da Caverna dos Elfos, na mina do velho ferreiro Godo, onde espíritos malignos não conseguem cruzar as águas. Mas a Marca no pescoço de Guts voltou a sangrar sem trégua: Apóstolos convergem em Midland para erguer um novo Eclipse capaz de partir a barreira da caverna. Com o braço de ferro, o elfo Puck e a colossal Matadora de Dragões, Guts parte outra vez contra a causalidade.",
		"quote": "\"Se os demônios querem o meu sangue, que venham arrancá-lo desta espada.\"",
		"accent": Color(0.94, 0.82, 0.56),
	},
]

const EPILOGUE_SLIDES: Array[Dictionary] = [
	{
		"art": "dawn_midland",
		"era": "EPÍLOGO  •  O ECLIPSE ADIADO",
		"title": "A RUPTURA DO ALTAR",
		"body": "O Apóstolo da Noite tombou entre cinzas e lava, e o céu carmesim sobre o Vale dos Apóstolos rachou sob o primeiro sopro frio da aurora. O ritual que ameaçava engolir Midland desfez-se em pó antes que a Mão de Deus pudesse reclamar novas almas.",
		"quote": "\"Por hoje, a corrente da causalidade partiu-se contra o fio de uma espada humana.\"",
		"accent": Color(0.96, 0.78, 0.44),
	},
	{
		"art": "fairy_cave_peace",
		"era": "EPÍLOGO  •  CAVERNA DOS ELFOS",
		"title": "SOB AS ÁGUAS TRANQUILAS",
		"body": "De volta ao Vale de Godo, o sangramento incessante da Marca finalmente recua. Na penumbra serena da Caverna dos Elfos, Casca ergue o olhar sem fugir, enquanto Erica, Rickert e o velho ferreiro vigiam a forja acesa no vale.",
		"quote": "\"A raiva mantém um homem de pé na tormenta — mas é o que ele protege que o traz de volta.\"",
		"accent": Color(0.56, 0.88, 0.94),
	},
	{
		"art": "struggler_road",
		"era": "EPÍLOGO  •  O LUTADOR",
		"title": "ENQUANTO HOUVER NOITE",
		"body": "Para além das montanhas, o Falcão de Luz e a Mão de Deus ainda observam o tabuleiro do mundo. A jornada do Espadachim Negro está longe do fim — mas você permanece livre para explorar cada canto de Midland, concluir os contratos restantes e afiar seu aço para a próxima tempestade.",
		"quote": "\"Lute, resista e sobreviva... pois esta é a única espada de quem desafia a morte.\"",
		"accent": Color(0.94, 0.84, 0.58),
	},
]

## Brief atmospheric whispers shown once on first arrival at each stage (non-blocking).
const REGION_WHISPERS: Dictionary = {
	"casa_ferreiro": ["Puck", "Este vale já foi terra das fadas, Guts! Fale com o Rickert perto da forja — ele está procurando você."],
	"cemiterio_espadas": ["Guts", "Cada espada fincada nesta colina tem um nome que eu nunca vou esquecer."],
	"vale_cavernas": ["Puck", "Eca! Que cheiro de veneno e escamas velhas... A Marca já está formigando, Guts!"],
	"ruinas_templo": ["Guts", "Mármore antigo demais para Midland... E esse eco metálico lá dentro — é ele."],
	"campos_batalha": ["Guts", "Cem anos de guerra e ninguém enterrou direito os próprios mortos."],
	"arvore_espiral": ["Puck", "As raízes desta árvore brilham no plano astral! Dá pra sentir as fadas fugindo daqui..."],
	"mina_ferro": ["Puck", "Trilhos enferrujados e cheiro de sangue seco... Por que a gente sempre entra nesses buracos?!"],
	"lago_sangue": ["Guts", "Parece aquele lago... Calma. Não deixe a Fera tomar as rédeas aqui."],
	"bosque_bruxas": ["Puck", "Ei, não siga aquelas lanternas roxas! Magia de bruxa corrompida nunca acaba bem."],
	"pantano_sombras": ["Puck", "A lama vai puxar suas botas, Guts! E tem olhos olhando debaixo da névoa!"],
	"forte_mercenarios": ["Guts", "Desertores cobrando pedágio de sangue... Só mais aço no meu caminho."],
	"aldeia_destruida": ["Puck", "Fizeram isso em nome da Santa Sé?! Isso não é fé — é só crueldade vestida de branco!"],
	"montanhas_vento": ["Guts", "Esse vento corta igual lâmina. Mantenha a base firme no gelo."],
	"torre_condenacao": ["Puck", "Guts, esta torre inteira grita de dor... O ar lá no topo é igual ao de um Apóstolo!"],
	"castelo_windham": ["Guts", "Windham... O castelo pelo qual Griffith sacrificou tudo virou o covil de um verme."],
	"porto_vritanis": ["Puck", "Nenhum navio zarpa sob esta chuva. Tem coisa demais se mexendo sob o cais!"],
	"praia_eclipse": ["Guts", "Areia negra e maré vermelha... A Marca está ardendo como naquela noite."],
	"vale_apostolos": ["Guts", "Então é aqui. O último altar. Mostre a cara, Apóstolo da Noite!"],
}

## Boss entrance quotes displayed on entering the boss arena.
const BOSS_INTROS: Dictionary = {
	"serpente": ["Apóstolo Serpente", "\"Sss... O cheiro da Marca desceu até o meu ninho! Hoje minha carne engole o Espadachim Negro!\""],
	"cranio": ["Cavaleiro do Crânio", "\"Lutador... Se sua lâmina vacilar diante de mim, jamais cortará o que o aguarda no Vale dos Apóstolos. Mostre-me sua vontade!\""],
	"executor": ["Apóstolo Executor", "\"Mais um condenado que entrou na minha mina por conta própria! Sua cabeça vai enfeitar os trilhos!\""],
	"grao_inquisidor": ["Grão-Inquisidor", "\"Herege marcado pelo demônio! Ajoelhe-se diante das chamas da Santa Sé e confesse seus pecados!\""],
	"conde": ["O Conde", "\"Ora, ora... O brinquedo manco do Eclipse veio até o meu salão real! Vou devorá-lo pedaço por pedaço!\""],
	"tita": ["Apóstolo Titã", "\"A MARÉ VERMELHA SOBE! NENHUM HUMANO CRUZA A PRAIA DO ECLIPSE COM VIDA!\""],
	"noite": ["Apóstolo da Noite", "\"A causalidade já decidiu o destino da mulher na caverna, Lutador! Entregue sua Marca e testemunhe o Segundo Eclipse!\""],
}

## Evolving NPC speeches indexed by Campaign Act (1..6, 7 = epilogue complete).
const NPC_ACT_DIALOGUES: Dictionary = {
	"godo": {
		1: "A Matadora de Dragões precisa de fogo e martelo, Guts — nunca deixe o ódio enferrujar o aço. O Rickert está aflito com o que subiu para o Cemitério de Espadas.",
		2: "Esse sangue na sua Marca não mente, garoto. Algo grande acordou no sul de Midland — e aquele Cavaleiro de ossos nas Ruínas sabe o que é.",
		3: "A fenda astral está apertando o vale. Ajude a Erica com a Árvore Espiral e o Bosque antes que os pesadelos alcancem a Casca.",
		4: "A Santa Sé acha que limpa o mundo com fogueiras, mas só espalha desespero para os Apóstolos se fartarem. Derrube a Torre da Condenação.",
		5: "Você já aguentou mais aço e demônio do que dez exércitos. Fale com o Rickert sobre os selos e venha afiar a espada sempre que precisar.",
		6: "Se vai encarar o Apóstolo da Noite, leve cabeça fria e aço afiado. E lembre-se: voltar vivo para a Casca vale mais do que morrer num golpe heroico.",
		7: "Hmph... Você conseguiu mesmo, garoto. A forja continua acesa se quiser testar a lâmina pelo resto de Midland.",
	},
	"rickert": {
		1: "Guts, que bom te ver! Preparei munição nova pro canhão e virotes pra besta — mas preciso muito da sua ajuda no Cemitério de Espadas.",
		2: "Obrigado por proteger o memorial do Bando, Guts. Sempre que quiser recarregar o canhão de braço antes de uma dungeon, passa aqui na bancada.",
		3: "A Erica disse que a névoa no leste está estranha. Toma cuidado com as bruxas — meus virotes de aço quebram o feitiço delas de longe!",
		4: "A Torre da Condenação dá arrepios só de ouvir falar... Leve bastante pólvora contra aqueles inquisidores blindados!",
		5: "Finalmente decifrei as rotas dos selos! Conquistando três dungeons, a barreira do Vale dos Apóstolos vai pelos ares!",
		6: "O Vale dos Apóstolos está aberto! Todo o meu estoque de pólvora e virotes está à sua disposição, Guts. Acabe com aquele desgraçado!",
		7: "Você realmente deteve um segundo Eclipse, Guts... O Bando do Falcão teria orgulho de ver até onde você chegou.",
	},
	"erica": {
		1: "Oi, Guts! Colhi ervas da montanha e guardei Pó de Elfo. A Casca está quietinha na caverna, mas as águas do Vale das Cavernas andam estranhas...",
		2: "O Puck me contou das histórias de vocês. Sempre que se machucar nas ruínas, volte aqui que eu cuido das suas feridas!",
		3: "A Casca acordou assustada com o brilho roxo no céu do leste... Por favor, Guts, dê uma olhada na Árvore Espiral e no Bosque das Bruxas!",
		4: "Os refugiados que passaram pela ponte falaram de fogueiras enormes na Aldeia Destruída. Que horror o que a Inquisição anda fazendo...",
		5: "Você está sempre coberto de cinzas e sangue, Guts... Promete que não vai se esquecer de descansar na caverna quando a Fera apertar?",
		6: "A Casca olhou para a saída da caverna quando você pegou a espada hoje. Volte logo para ela, Guts — nós vamos estar esperando aqui!",
		7: "O céu clareou pela primeira vez em semanas! A Casca sorriu perto do riacho hoje de manhã — obrigada por tudo, Guts!",
	},
	"casca": {
		1: "O ar antigo da Terra das Fadas afasta os espíritos maus... Casca observa o fogo distante da forja em silêncio, mas sua presença calma aplaca a tempestade dentro de você.",
		2: "Na penumbra da caverna, a água cristalina brilha em azul suave. Apenas ficar perto dela já faz a Marca doer menos.",
		3: "Quando você se aproxima, Casca aperta o xale contra os ombros — assustada pelos ecos do Eclipse, mas segura sob a barreira das fadas.",
		4: "O murmúrio da água subterrânea abafa o som distante das batalhas. Ficar aqui por um instante afasta a sombra da Fera Interior.",
		5: "Mesmo sem palavras, Casca parece sentir que a noite mais longa está chegando. O silêncio da caverna devolve foco ao seu coração.",
		6: "Antes da batalha final no Vale dos Apóstolos, o refúgio da Caverna dos Elfos lembra a Guts o verdadeiro motivo de sua lâmina.",
		7: "A barreira da Caverna dos Elfos brilha serena. Casca não recua ao vê-lo chegar; a tempestade interior, por ora, adormece.",
	},
}

## Full Codex of Midland (~54 entries across 4 categories).
const CODEX_CATEGORIES: Array[Dictionary] = [
	{"id": "cronicas", "label": "Crônicas"},
	{"id": "personagens", "label": "Personagens"},
	{"id": "regioes", "label": "Regiões"},
	{"id": "bestiario", "label": "Bestiário"},
]

const CODEX_ORDER: Array[String] = [
	# Crônicas (12)
	"cronica_prologo", "cronica_marca", "cronica_matadora", "cronica_caverna_elfos",
	"cronica_bando_falcao", "cronica_causalidade", "cronica_plano_astral", "cronica_santa_se",
	"cronica_fera_interior", "cronica_behelits", "cronica_apostolos", "cronica_epilogo",
	# Personagens (7)
	"char_guts", "char_casca", "char_puck", "char_godo", "char_rickert", "char_erica", "char_cranio",
	# Regiões (18)
	"reg_casa_ferreiro", "reg_cemiterio_espadas", "reg_vale_cavernas", "reg_ruinas_templo",
	"reg_campos_batalha", "reg_arvore_espiral", "reg_mina_ferro", "reg_lago_sangue",
	"reg_bosque_bruxas", "reg_pantano_sombras", "reg_forte_mercenarios", "reg_aldeia_destruida",
	"reg_montanhas_vento", "reg_torre_condenacao", "reg_castelo_windham", "reg_porto_vritanis",
	"reg_praia_eclipse", "reg_vale_apostolos",
	# Bestiário (17)
	"mob_zumbi", "mob_cao", "mob_cao_osso", "mob_gargula", "mob_cavaleiro", "mob_cacador",
	"mob_bruxa", "mob_inquisidor", "mob_esgrimista", "mob_executor", "mob_serpente",
	"mob_centauro", "mob_conde", "mob_cranio", "mob_grao_inquisidor", "mob_tita", "mob_noite",
]

const CODEX: Dictionary = {
	# ------------------------------------------------------------------ CRÔNICAS
	"cronica_prologo": {
		"category": "cronicas",
		"title": "O Eclipse",
		"subtitle": "O dia em que o sol morreu sobre o lago",
		"icon": "res://assets/icons/behelit_desperto.png",
		"body": "Uma vez a cada duzentos e dezesseis anos, quando o detentor do Behelit Carmesim atinge o fundo absoluto do desespero, o plano físico e o plano astral colidem no Eclipse. Naquele altar de carne e rostos petrificados, Griffith — outrora o luminoso líder do Bando do Falcão — sacrificou seus companheiros para renascer como Femto, o quinto membro da Mão de Deus.\n\nDe toda a companhia, apenas Guts e Casca escaparam com vida, carregando na carne a maldição que jamais cicatriza.",
	},
	"cronica_marca": {
		"category": "cronicas",
		"title": "A Marca do Sacrifício",
		"subtitle": "O estigma que atrai a escuridão",
		"icon": "res://assets/icons/marca_sacrificio.png",
		"body": "Gravada no pescoço de Guts e no peito de Casca durante o Eclipse, a Marca do Sacrifício anuncia a todas as criaturas do Interstício que seus portadores são oferendas ainda não devoradas.\n\nSempre que demônios, espíritos malignos ou Apóstolos se aproximam, a Marca arde e sangra — tornando cada noite fora da Caverna dos Elfos uma luta contínua pela sobrevivência.",
	},
	"cronica_matadora": {
		"category": "cronicas",
		"title": "A Matadora de Dragões",
		"subtitle": "Um bloco bruto de ferro forjado por Godo",
		"icon": "res://assets/icons/matadora_dragoes.png",
		"body": "\"Grande demais para ser chamada de espada. Maciça, espessa, pesada e bruta demais. Na verdade, era mais parecida com uma laje de ferro.\"\n\nForjada anos atrás por Godo sob uma ordem absurda de um rei que exigia uma lâmina capaz de matar um dragão, a arma ficou esquecida no celeiro até Guts erguê-la contra o primeiro Apóstolo que atacou a mina. Banhada noite após noite no sangue de entidades astrais, sua lâmina aprendeu a ferir até aquilo que não pertence totalmente ao mundo mortal.",
	},
	"cronica_caverna_elfos": {
		"category": "cronicas",
		"title": "A Caverna dos Elfos",
		"subtitle": "O último refúgio de Casca",
		"icon": "res://assets/icons/icon_po_de_elfo.png",
		"body": "Escavada sob a montanha onde Godo mantém sua forja, a Caverna dos Elfos guarda resquícios da antiga Terra das Fadas. Suas águas frias e o ar saturado de presença élfica repelem espíritos malignos e abafam o chamado da Marca do Sacrifício.\n\nEnquanto a barreira permanecer intacta, Casca pode descansar sem ser dilacerada pelos espectros da noite — motivo pelo qual Guts não pode permitir que um novo Eclipse rompa a proteção do vale.",
	},
	"cronica_bando_falcao": {
		"category": "cronicas",
		"title": "O Bando do Falcão",
		"subtitle": "As lâminas fincadas na colina",
		"icon": "res://assets/icons/espada_ferro.png",
		"body": "Mercenários que conquistaram a fortaleza impenetrável de Doldrey e encerraram a Guerra dos Cem Anos em favor de Midland. Judeau, Pippin, Corkus, Gaston e tantos outros deram a vida pelo sonho do Falcão Branco, apenas para serem traídos no altar do Eclipse.\n\nRickert, que estava fora da área do sacrifício, forjou e cravou uma espada na colina para cada companheiro perdido — um cemitério sem corpos, vigiado apenas pelo vento.",
	},
	"cronica_causalidade": {
		"category": "cronicas",
		"title": "A Corrente da Causalidade",
		"subtitle": "O fluxo invisível que guia os mortais",
		"icon": "res://assets/icons/pingente_marca.png",
		"body": "Segundo o Cavaleiro do Crânio, o mundo segue uma corrente impiedosa de causa e efeito tecida por forças além da compreensão humana. Ainda assim, quem existe no Interstício — como um peixe que salta para fora da superfície da água — pode criar pequenas ondas capazes de desviar o curso do destino.\n\nÉ essa centelha mínima de resistência que define um Lutador.",
	},
	"cronica_plano_astral": {
		"category": "cronicas",
		"title": "O Plano Astral e a Árvore Espiral",
		"subtitle": "Onde sonhos, fadas e pesadelos coexistem",
		"icon": "res://assets/icons/cristais_exp.png",
		"body": "Por trás do mundo tangível existe o Plano Astral, lar de seres etéreos — de elfos benévolos como Puck até os demônios mais profundos do abismo. Em pontos antigos como a Árvore Espiral do Mundo e o Bosque das Bruxas, a fronteira entre as camadas torna-se fina.\n\nA convergência dos Apóstolos em Midland estica essa fenda como um tendão prestes a arrebentar.",
	},
	"cronica_santa_se": {
		"category": "cronicas",
		"title": "A Santa Sé e a Inquisição",
		"subtitle": "A cruzada cega contra o desespero",
		"icon": "res://assets/icons/icon_capa_rasgada.png",
		"body": "Diante das pragas, da fome e das criaturas que brotam das sombras de Midland, a Santa Sé respondeu com ferro quente e fogueiras. Sob o comando do Grão-Inquisidor na Torre da Condenação, aldeias inteiras são reduzidas a cinzas sob acusação de heresia.\n\nIrônico e cruel: quanto maior o pavor e o sofrimento espalhados pelos inquisidores, mais forte se torna a maré demoníaca que eles juram destruir.",
	},
	"cronica_fera_interior": {
		"category": "cronicas",
		"title": "A Fera Interior",
		"subtitle": "O cão negro nascido da fúria de Guts",
		"icon": "res://assets/icons/marca_sacrificio.png",
		"body": "Dentro da mente dilacerada de Guts ronda uma sombra em forma de cão monstruoso — a encarnação de seu ódio, de sua culpa e do desejo implacável de despedaçar tudo o que lhe tirou o Bando do Falcão.\n\nQuando a Sanidade despenca e a Fúria explode em combate, a Fera empresta força sobre-humana ao Espadachim Negro — mas cobra o preço tentando fazê-lo esquecer de Casca e transformar sua vida em pura carnificina.",
	},
	"cronica_behelits": {
		"category": "cronicas",
		"title": "Behelits e a Mão de Deus",
		"subtitle": "As chaves de carne para o abismo",
		"icon": "res://assets/icons/behelit_maldito.png",
		"body": "Pedras ovais com traços humanos embaralhados — olhos, nariz e boca adormecidos — os Behelits são enviados ao mundo humano para encontrar seus donos no instante exato em que o desespero os parte ao meio.\n\nQuando ativado por lágrimas ou sangue, um Behelit comum convoca os cinco anjos caídos da Mão de Deus para transformar um mortal em Apóstolo. Já o raro Behelit Carmesim existe apenas para coroar um novo membro da própria Mão de Deus.",
	},
	"cronica_apostolos": {
		"category": "cronicas",
		"title": "A Natureza dos Apóstolos",
		"subtitle": "Humanos que trocaram o que amavam por poder",
		"icon": "res://assets/icons/lamina_eclipse.png",
		"body": "Cada Apóstolo foi um dia um ser humano frágil, consumido pelo medo da morte, pela humilhação ou pela ambição. Para renascer como monstro imortal, cada um deles precisou sacrificar aquilo que lhe era mais precioso.\n\nEmbora assumam formas colossais — serpentes, vermes blindados, titãs de magma ou senhores da noite —, no fundo de todos eles ainda resta o coração pequeno e covarde de quem escolheu o abismo.",
	},
	"cronica_epilogo": {
		"category": "cronicas",
		"title": "O Lutador Contra o Destino",
		"subtitle": "O Segundo Eclipse adiado",
		"icon": "res://assets/icons/matadora_dragoes.png",
		"body": "Ao destruir o Apóstolo da Noite no coração do Vale dos Apóstolos, Guts impediu que o ritual rasgasse a barreira da Caverna dos Elfos. A Marca não desapareceu — e os senhores do abismo continuam além do horizonte —, mas pela primeira vez desde o Eclipse, a espada do Espadachim Negro não foi erguida apenas por vingança: ela protegeu o que ainda restava de sua humanidade.",
	},

	# ------------------------------------------------------------------ PERSONAGENS
	"char_guts": {
		"category": "personagens",
		"title": "Guts",
		"subtitle": "O Espadachim Negro • O Lutador",
		"icon": "res://assets/icons/matadora_dragoes.png",
		"body": "Nascido sob um cadáver enforcado e criado entre mercenários, Guts sobreviveu ao impensável durante o Eclipse. Sem o olho direito e com um braço esquerdo de ferro que esconde uma besta de repetição e um canhão de mão, ele vaga por Midland caçando Apóstolos com a colossal Matadora de Dragões.\n\nPor trás da couraça brutal e da Fera Interior que rugem em sua mente, Guts carrega um único juramento silencioso: manter Casca viva a qualquer custo.",
	},
	"char_casca": {
		"category": "personagens",
		"title": "Casca",
		"subtitle": "Ex-Comandante do Bando do Falcão",
		"icon": "res://assets/npcs/npc_casca.png",
		"body": "Outrora a guerreira mais corajosa do Bando do Falcão e o grande amor de Guts, Casca teve sua mente despedaçada pelos horrores do Eclipse. Incapaz de falar e assombrada por lembranças que não compreende, ela encontrou proteção na Caverna dos Elfos sob os cuidados de Erica e Godo.\n\nSua simples presença lembra a Guts que existe algo mais valioso do que a vingança.",
	},
	"char_puck": {
		"category": "personagens",
		"title": "Puck",
		"subtitle": "Elfo Companheiro da Floresta",
		"icon": "res://assets/npcs/npc_puck.png",
		"body": "Um elfo curioso e tagarela que decidiu seguir Guts depois de ser salvo de bandidos. Embora Guts finja não se importar, o pó curativo de Puck, sua sensibilidade para a magia astral e seu humor teimoso são muitas vezes o único fio que impede o Espadachim Negro de afundar de vez na escuridão.",
	},
	"char_godo": {
		"category": "personagens",
		"title": "Godo",
		"subtitle": "Mestre Ferreiro do Vale da Mina",
		"icon": "res://assets/npcs/npc_godo.png",
		"body": "Um velho ferreiro ranzinza que abandonou a corte após forjar a gigantesca Matadora de Dragões. Vivendo isolado perto da antiga mina élfica com sua filha adotiva Erica, Godo acolheu Guts, Casca e Rickert sem fazer perguntas.\n\nPoucos homens têm coragem de olhar nos olhos do Espadachim Negro e lembrá-lo de que o ódio é apenas uma forma de fugir da própria dor.",
	},
	"char_rickert": {
		"category": "personagens",
		"title": "Rickert",
		"subtitle": "Sobrevivente do Falcão e Engenheiro de Armas",
		"icon": "res://assets/npcs/npc_rickert.png",
		"body": "O membro mais jovem do antigo Bando do Falcão. Poupado do Eclipse por estar no acampamento dos feridos, Rickert encontrou forças ao lado de Godo para se tornar um inventor brilhante — criando o braço protético com canhão, a besta de repetição e as bombas que permitem a Guts enfrentar monstros dez vezes maiores do que um homem.",
	},
	"char_erica": {
		"category": "personagens",
		"title": "Erica",
		"subtitle": "Guardiã do Chalé e Cuidadora de Casca",
		"icon": "res://assets/npcs/npc_erica.png",
		"body": "Criada por Godo como filha, Erica traz calor humano a um vale cercado por monstros. Incansável e generosa, ela colhe ervas nas montanhas, prepara frascos de Pó de Elfo e vigia Casca dia e noite dentro da Caverna dos Elfos.",
	},
	"char_cranio": {
		"category": "personagens",
		"title": "Cavaleiro do Crânio",
		"subtitle": "Inimigo dos Inumanos",
		"icon": "res://assets/icons/behelit_desperto.png",
		"body": "Um espectro blindado de origem milenar que cavalga através das fendas do tempo e do espaço caçando a Mão de Deus. Foi ele quem invadiu o Eclipse para salvar Guts e Casca da aniquilação certa.\n\nEnigmático e implacável, ele chama Guts de \"Lutador\" e surge nos pontos de junção da causalidade — tanto como guia sombrio quanto como prova de fogo para testar a força de sua lâmina.",
	},

	# ------------------------------------------------------------------ REGIÕES (18)
	"reg_casa_ferreiro": {
		"category": "regioes",
		"title": "Casa do Ferreiro (Vale de Godo)",
		"subtitle": "Zona Segura  •  Refúgio da Mina",
		"icon": "res://assets/icons/icon_po_de_elfo.png",
		"body": "Encravado entre montanhas nevadas e atravessado por um riacho frio, o vale abriga a forja de Godo, a oficina de Rickert, o chalé de Erica e a Caverna dos Elfos. Suas águas ancestrais repelem os espíritos da noite — mas a ponte de pedra a leste abre direto para as estradas amaldiçoadas de Midland.",
	},
	"reg_cemiterio_espadas": {
		"category": "regioes",
		"title": "Cemitério de Espadas",
		"subtitle": "Área Aberta  •  Perigo 1/7",
		"icon": "res://assets/icons/espada_ferro.png",
		"body": "Uma colina varrida por cinzas onde dezenas de espadas enferrujadas estão fincadas na terra — cada qual erguida por Rickert em memória de um guerreiro do Bando do Falcão que não teve corpo para enterrar.",
	},
	"reg_vale_cavernas": {
		"category": "regioes",
		"title": "Vale das Cavernas",
		"subtitle": "Dungeon  •  Perigo 2/7",
		"icon": "res://assets/icons/behelit_maldito.png",
		"body": "Uma rede úmida de túneis subterrâneos cortados por rios frios. O Apóstolo Serpente escolheu suas câmaras mais fundas para chocar sua peçonha e emboscar viajantes perdidos nas montanhas.",
	},
	"reg_ruinas_templo": {
		"category": "regioes",
		"title": "Ruínas do Templo Antigo",
		"subtitle": "Dungeon  •  Perigo 2/7",
		"icon": "res://assets/icons/pingente_marca.png",
		"body": "Colunas de mármore anterior à fundação de Midland, tomadas por musgo e vaga-lumes pálidos. Nos salões internos, ecos de eras esquecidas atraem gárgulas e o próprio Cavaleiro do Crânio.",
	},
	"reg_campos_batalha": {
		"category": "regioes",
		"title": "Campos de Batalha",
		"subtitle": "Área Aberta  •  Perigo 2/7",
		"icon": "res://assets/icons/espada_ferro.png",
		"body": "Planícies calcinadas onde Midland e Chuder sangraram durante cem anos. Sob a chuva de brasas, os cadáveres de antigos lanceiros voltam a marchar guiados pelo ódio do Apóstolo Centauro.",
	},
	"reg_arvore_espiral": {
		"category": "regioes",
		"title": "Árvore Espiral do Mundo",
		"subtitle": "Área Aberta  •  Perigo 3/7",
		"icon": "res://assets/icons/cristais_exp.png",
		"body": "Encruzilhada natural no coração de Midland. Suas raízes antigas mergulham tão fundo que encostam no Plano Astral, fazendo da clareira um farol para bruxas, gárgulas e Apóstolos.",
	},
	"reg_mina_ferro": {
		"category": "regioes",
		"title": "Mina de Ferro Abandonada",
		"subtitle": "Dungeon  •  Perigo 3/7",
		"icon": "res://assets/icons/braco_ferro.png",
		"body": "Antigas galerias escavadas para extrair minério negro de altíssima pureza. Quando o Apóstolo Executor tomou os túneis, os mineiros ficaram presos para sempre no escuro.",
	},
	"reg_lago_sangue": {
		"category": "regioes",
		"title": "Lago de Sangue",
		"subtitle": "Área Aberta  •  Perigo 3/7",
		"icon": "res://assets/icons/marca_sacrificio.png",
		"body": "Um vale fechado onde a água vermelha estagnada reflete um céu eternamente ferido. O local evoca memórias insuportáveis do Eclipse e desperta a Fera Interior em qualquer portador da Marca.",
	},
	"reg_bosque_bruxas": {
		"category": "regioes",
		"title": "Bosque das Bruxas",
		"subtitle": "Área Aberta  •  Perigo 3/7",
		"icon": "res://assets/icons/icon_po_de_elfo.png",
		"body": "Floresta fechada de musgo denso iluminada por lanternas violetas. Outrora território de eremitas e espíritos da mata, hoje foi invadida por bruxas corrompidas e matilhas espectrais.",
	},
	"reg_pantano_sombras": {
		"category": "regioes",
		"title": "Pântano das Sombras",
		"subtitle": "Área Aberta  •  Perigo 3/7",
		"icon": "res://assets/icons/elixir_vida.png",
		"body": "Brejos fétidos envolvidos por névoa esverdeada que retém os pés dos viajantes. Apesar do perigo constante, suas margens escondem raízes raras capazes de abrandar pesadelos astrais.",
	},
	"reg_forte_mercenarios": {
		"category": "regioes",
		"title": "Forte dos Mercenários",
		"subtitle": "Área Aberta  •  Perigo 4/7",
		"icon": "res://assets/icons/canhao_duplo.png",
		"body": "Paliçada de madeira e pedra tomada por desertores após o colapso dos exércitos de Midland. Sob o comando do Esgrimista do Vento, saqueiam caravanas e cobram pedágio em sangue.",
	},
	"reg_aldeia_destruida": {
		"category": "regioes",
		"title": "Aldeia Destruída",
		"subtitle": "Área Aberta  •  Perigo 4/7",
		"icon": "res://assets/icons/icon_capa_rasgada.png",
		"body": "O que restou de um vilarejo camponês após a passagem de uma coluna da Inquisição. As vigas ainda queimam sob cinzas quentes enquanto fanáticos patrulham os corpos.",
	},
	"reg_montanhas_vento": {
		"category": "regioes",
		"title": "Montanhas do Vento",
		"subtitle": "Área Aberta  •  Perigo 4/7",
		"icon": "res://assets/icons/icon_capa_rasgada.png",
		"body": "Cordilheira gelada ao norte de Midland onde rajadas constantes empurram homens desatentos para os desfiladeiros. O frio preserva tanto os ossos quanto o ódio dos que ali pereceram.",
	},
	"reg_torre_condenacao": {
		"category": "regioes",
		"title": "Torre da Condenação",
		"subtitle": "Dungeon  •  Perigo 5/7",
		"icon": "res://assets/icons/pingente_marca.png",
		"body": "Fortaleza eclesiástica erguida sobre séculos de tortura e execuções em massa. No topo, envolto em fogo sagrado distorcido, o Grão-Inquisidor julga vivos e mortos com igual crueldade.",
	},
	"reg_castelo_windham": {
		"category": "regioes",
		"title": "Castelo de Windham",
		"subtitle": "Dungeon  •  Perigo 5/7",
		"icon": "res://assets/icons/moedas_ouro.png",
		"body": "A antiga capital brilhante de Midland, agora mergulhada em ruína e silêncio fúnebre. O Conde transformou os salões de mármore e tapetes reais em seu próprio terreno de caça.",
	},
	"reg_porto_vritanis": {
		"category": "regioes",
		"title": "Porto de Vritanis",
		"subtitle": "Área Aberta  •  Perigo 5/7",
		"icon": "res://assets/icons/balista_estilhas.png",
		"body": "Grande porto mercantil castigado por tempestades incessantes. Com os navios apodrecendo nos ancoradouros, mercenários desesperados e feras rastejantes disputam o cais.",
	},
	"reg_praia_eclipse": {
		"category": "regioes",
		"title": "Praia do Eclipse",
		"subtitle": "Dungeon  •  Perigo 6/7",
		"icon": "res://assets/icons/behelit_desperto.png",
		"body": "Costa vulcânica de areia negra banhada por ondas avermelhadas. O ar vibra com a mesma pressão sufocante da noite do sacrifício, e o colossal Apóstolo Titã guarda sua passagem.",
	},
	"reg_vale_apostolos": {
		"category": "regioes",
		"title": "Vale dos Apóstolos",
		"subtitle": "Dungeon Final  •  Perigo 7/7",
		"icon": "res://assets/icons/lamina_eclipse.png",
		"body": "Uma fenda viva de carne petrificada e veios de lava no extremo sudeste de Midland. Selada pelo sangue de três fortalezas, guarda o altar onde o Apóstolo da Noite tenta rasgar o céu e invocar o Segundo Eclipse.",
	},

	# ------------------------------------------------------------------ BESTIÁRIO (17)
	"mob_zumbi": {
		"category": "bestiario",
		"enemy_id": "zumbi",
		"title": "Zumbi de Guerra",
		"subtitle": "Cadáver Reanimado  •  Infantaria dos Mortos",
		"icon": "res://assets/enemies/zumbi.png",
		"body": "Soldados tombados nas guerras de Midland cujos ossos são movidos pelos espíritos malignos atraídos pela Marca do Sacrifício. Lentos, mas incansáveis em grupo.\n\nTática: aproveite o preparo lento de seu golpe vertical para cortá-los em sequência com o combo de 4 golpes da Matadora.",
	},
	"mob_cao": {
		"category": "bestiario",
		"enemy_id": "cao",
		"title": "Cão Demônio",
		"subtitle": "Fera do Interstício  •  Caçador Veloz",
		"icon": "res://assets/enemies/cao.png",
		"body": "Cães selvagens possuídos por espíritos famintos da noite. Atacam em matilhas, saltando direto na garganta de qualquer portador da Marca.\n\nTática: quando o brilho carmesim surgir no chão, role para o lado ([Espaço]) para escapar do bote e contra-atacar na recuperação.",
	},
	"mob_cao_osso": {
		"category": "bestiario",
		"enemy_id": "cao_osso",
		"title": "Cão Esquelético",
		"subtitle": "Construto Ósseo  •  Batedor Gélido",
		"icon": "res://assets/enemies/cao_osso.png",
		"body": "Restos secos de lobos e mastins unidos por frio astral. Ainda mais rápidos que os cães demoníacos, costumam cercar presas nas minas, pântanos e montanhas nevadas.\n\nTática: rajadas curtas da Besta ([K]) derrubam-nos antes que fechem distância.",
	},
	"mob_gargula": {
		"category": "bestiario",
		"enemy_id": "gargula",
		"title": "Gárgula",
		"subtitle": "Demônio Alado  •  Predador Aéreo",
		"icon": "res://assets/enemies/gargula.png",
		"body": "Criaturas de couro cinzento e asas rasgadas que vigiam templos, torres e encruzilhadas astrais. Mergulham em rasante com garras duplas sobre quem atravessa seu território.\n\nTática: espere o mergulho passar pelo ponto marcado e puna enquanto pousam.",
	},
	"mob_cavaleiro": {
		"category": "bestiario",
		"enemy_id": "cavaleiro",
		"title": "Cavaleiro de Ferro",
		"subtitle": "Guarda Blindado  •  Infantaria Pesada",
		"icon": "res://assets/enemies/cavaleiro.png",
		"body": "Antigos homens de armas presos às próprias armaduras completas — alguns desertores cruéis, outros cadáveres erguidos pelo ressentimento. Não recuam facilmente aos golpes comuns.\n\nTática: ataques carregados, o Canhão de Braço ([C]) ou a Fúria ([Q]) quebram sua guarda com facilidade.",
	},
	"mob_cacador": {
		"category": "bestiario",
		"enemy_id": "cacador",
		"title": "Caçador Mercenário",
		"subtitle": "Atirador de Besta  •  Emboscador",
		"icon": "res://assets/enemies/cacador.png",
		"body": "Batedores pagos a peso de ouro para abater fugitivos à distância com virotes pesados de aço. Evitam combate corpo a corpo, mantendo sempre vários metros de vantagem.\n\nTática: pressione-os com corrida ([Shift]) e rolamento lateral assim que a mira dourada se concentrar.",
	},
	"mob_bruxa": {
		"category": "bestiario",
		"enemy_id": "bruxa",
		"title": "Bruxa das Trevas",
		"subtitle": "Conjuradora Corrompida  •  Magia Astral",
		"icon": "res://assets/enemies/bruxa.png",
		"body": "Praticantes de artes antigas que cederam aos sussurros do abismo. Invocam fogos-fátuos violetas que perseguem suavemente o alvo pelo campo de batalha.\n\nTática: elimine-as primeiro com a Besta ou avançando entre os projéteis antes que encham a arena de orbes.",
	},
	"mob_inquisidor": {
		"category": "bestiario",
		"enemy_id": "inquisidor",
		"title": "Inquisidor Fanático",
		"subtitle": "Ordem da Santa Sé  •  Carrasco",
		"icon": "res://assets/enemies/inquisidor.png",
		"body": "Zelotes armados com manguais pesados que acreditam purificar Midland através da dor. A febre religiosa os torna indiferentes às próprias feridas.\n\nTática: afaste-se do círculo alaranjado quando erguerem a arma para o impacto de área.",
	},
	"mob_esgrimista": {
		"category": "bestiario",
		"enemy_id": "esgrimista",
		"title": "Esgrimista do Vento",
		"subtitle": "Campeão Mercenário  •  Duelista",
		"icon": "res://assets/enemies/esgrimista.png",
		"body": "Um mestre espadachim que trocou a honra por pilhagem no Forte dos Mercenários. Suas estocadas rasgam o ar tão rápido que parecem lâminas de vento puro.\n\nTática: desvie perpendicularmente da linha azul de investida — ele fica exposto logo após frear.",
	},
	"mob_executor": {
		"category": "bestiario",
		"enemy_id": "executor",
		"title": "Apóstolo Executor",
		"subtitle": "Senhor da Mina  •  Apóstolo Menor",
		"icon": "res://assets/enemies/executor.png",
		"body": "Um antigo carrasco de masmorra que usou seu Behelit para nunca mais largar o machado. Enorme e brutal, esmaga pedra e osso enquanto ergue os mortos da mina.\n\nTática: evite ficar preso contra as paredes durante o impacto de choque e use o Canhão para interromper o avanço.",
	},
	"mob_serpente": {
		"category": "bestiario",
		"enemy_id": "serpente",
		"title": "Apóstolo Serpente",
		"subtitle": "Senhor das Cavernas  •  Apóstolo",
		"icon": "res://assets/enemies/serpente.png",
		"body": "Um nobre cruel transformado em cobra gigantesca de escamas blindadas. Governa pelo terror e cospe rajadas parabólicas de peçonha que transformam o chão em ácido fervente.\n\nTática: não pise nas poças verdes deixadas pelo veneno e ataque seu flanco logo após a investida rastejante.",
	},
	"mob_centauro": {
		"category": "bestiario",
		"enemy_id": "centauro",
		"title": "Apóstolo Centauro",
		"subtitle": "Campeão de Guerra  •  Apóstolo",
		"icon": "res://assets/enemies/centauro.png",
		"body": "Um cavaleiro de guerra fundido para sempre à sua montaria em carne e ferro. Percorre os Campos de Batalha e as montanhas derrubando tudo com uma lança monstruosa.\n\nTática: jamais recue em linha reta — role lateralmente no fim da carga para punir pelas costas.",
	},
	"mob_conde": {
		"category": "bestiario",
		"enemy_id": "conde",
		"title": "O Conde",
		"subtitle": "Senhor de Windham  •  Apóstolo",
		"icon": "res://assets/enemies/conde.png",
		"body": "Um governante devorado pela traição que sacrificou o que mais amava para renascer como um verme titânico e regenerativo. Dispara sacos de bile parasitária que se dividem em gotas corrosivas no ar.\n\nTática: mantenha distância média quando ele inchar para disparar em anel, depois avance com Fúria ativada.",
	},
	"mob_cranio": {
		"category": "bestiario",
		"enemy_id": "cranio",
		"title": "Cavaleiro do Crânio",
		"subtitle": "Senhor das Ruínas  •  Arauto da Causalidade",
		"icon": "res://assets/enemies/cranio.png",
		"body": "Mais do que um inimigo, um juiz implacável. Sua espada temperada com Behelits corta o próprio tecido do espaço, disparando ondas verticais roxas que rasgam a arena.\n\nTática: observe o brilho violeta da espada e role através do intervalo das ondas espaciais.",
	},
	"mob_grao_inquisidor": {
		"category": "bestiario",
		"enemy_id": "grao_inquisidor",
		"title": "Grão-Inquisidor",
		"subtitle": "Senhor da Torre da Condenação  •  Pseudo-Apóstolo",
		"icon": "res://assets/enemies/inquisidor.png",
		"body": "O líder fanático que confundiu a própria sede de sangue com vontade divina. Invoca cruzes giratórias de fogo que explodem em pilares verticais ardentes e chama fanáticos para cercar o condenado.\n\nTática: saia da trajetória das cruzes em chamas antes que irrompam em colunas de fogo e limpe os reforços rapidamente.",
	},
	"mob_tita": {
		"category": "bestiario",
		"enemy_id": "tita",
		"title": "Apóstolo Titã",
		"subtitle": "Senhor da Praia do Eclipse  •  Apóstolo Maior",
		"icon": "res://assets/enemies/tita.png",
		"body": "Uma montanha viva de músculo queimado e magma que ruge através de uma bocarra aberta no próprio peito. Lança rochas vulcânicas quicantes que geram ondas sísmicas ao tocar a areia negra.\n\nTática: respeite o segundo quique das pedras de magma e use o Canhão de Braço quando a bocarra se abrir.",
	},
	"mob_noite": {
		"category": "bestiario",
		"enemy_id": "noite",
		"title": "Apóstolo da Noite",
		"subtitle": "Senhor do Vale dos Apóstolos  •  Arauto do Segundo Eclipse",
		"icon": "res://assets/enemies/noite.png",
		"body": "O regente sombrio que reuniu os Apóstolos em Midland para rasgar o céu outra vez e devorar o refúgio de Casca. Dispara garras de sombra que pairam por um instante antes de acelerar violentamente, além de invocar gárgulas sob a luz do Eclipse.\n\nTática: aguarde a aceleração das ondas sombrias para rolar no tempo certo, guarde a Fúria ([Q]) para as janelas pós-anel e acabe com a horda derrubando o próprio senhor.",
	},
}

static func get_entry(id: String) -> Dictionary:
	return CODEX.get(id, {})

static func entries_in_category(cat: String) -> Array[String]:
	var out: Array[String] = []
	for id: String in CODEX_ORDER:
		if String(CODEX[id].get("category", "")) == cat:
			out.append(id)
	return out

static func region_entry_id(stage_id: String) -> String:
	return "reg_" + stage_id

static func mob_entry_id(enemy_id: String) -> String:
	return "mob_" + enemy_id

static func npc_entry_id(npc_id: String) -> String:
	return "char_" + npc_id

static func get_npc_speech(npc_id: String, act: int) -> String:
	var table: Dictionary = NPC_ACT_DIALOGUES.get(npc_id, {})
	if table.is_empty():
		return ""
	var clamped := clampi(act, 1, 7)
	return String(table.get(clamped, table.get(1, "")))
