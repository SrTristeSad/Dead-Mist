# Dead Mist — substituição local de áudio

Cada evento usa o primeiro recurso importado com nome correspondente, procurando WAV e depois OGG. Sem arquivo, usa o gerador procedural. Use sons próprios ou licenciados para o jogo; não publique arquivos de terceiros sem autorização.

| Nome (sem extensão) | Evento |
|---|---|
| wind | vento em loop |
| rain | chuva em loop |
| step | passo |
| wet_step | passo na chuva |
| wood | coleta de madeira |
| stone | coleta de pedra ou ferro |
| gather | coleta de outros recursos |
| build | construção |
| door | porta ou portão |
| animal_chicken | galinha |
| animal_rabbit | coelho |
| animal_cow | bovino |
| animal_pig | porco |
| animal_dog | cachorro |

Feche e reabra o projeto para importar novos sons. Preferir mono WAV PCM16 ou OGG; vento e chuva devem ser loops contínuos. O código ativa repetição somente nos dois ambientes.
