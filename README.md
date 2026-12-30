# Convite na fazenda

Painel ilustrado para planejar um aniversário infantil em hotel-fazenda ou resort perto de São Paulo e no sul de Minas.

- Ranking de 27 hotéis, ajustado por preço, distância, nota, cancelamento, pensão e gratuidade para criança
- Lista de desejos, hotéis excluídos e comparação de três opções
- Lista de convidados e mensagem de cotação pronta para enviar
- Trilha de prazos calculada a partir da data da viagem

## Como usar

Abra a página e preencha nome, data, idade e teto de gasto. Use “Copiar link da festa” para convidar outras pessoas: quem tem o link vê e muda a mesma lista, que se atualiza sozinha.

## Sobre os preços

São valores de referência, consultados em dezembro de 2026 para um fim de semana de fevereiro de 2027. Confirme com o hotel antes de reservar. Projeto independente, sem vínculo com os hotéis nem com o Booking.

## Técnica

Um único arquivo `index.html`, sem etapa de build. As fontes vêm do Google Fonts. A sincronização usa duas funções no Supabase, criadas por `banco.sql`; sem elas, a página salva só no navegador.
