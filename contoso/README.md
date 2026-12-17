# Vendas Contoso · do SQL Server ao Power BI

Dashboard de vendas de um varejo global de eletrônicos (2007–2009). Fiz o caminho todo: do banco **ContosoRetailDW** no SQL Server até um relatório de 3 páginas publicado na web, com os valores convertidos de dólar para **reais**.

🔗 **[Abrir o relatório interativo](https://app.powerbi.com/view?r=eyJrIjoiNTIxMmQ5MDEtM2MzNC00NGEzLWFlYzgtMTE2NTllOTRkMTY5IiwidCI6IjJjY2NjNTE4LWUxNjUtNDE0NC1hYWQ0LTRlNWMxZjYwMjJlMiJ9)** · também está no meu [portfólio](https://iagoafr.github.io/#projetos).

---

## O problema

Eu queria um relatório que respondesse, em poucos cliques, a três perguntas de negócio:

1. **Como as vendas evoluíram** e de onde vem o faturamento (canal, país, categoria)?
2. **Quanto as devoluções e os descontos custam** e onde eles se concentram?
3. **Como as lojas e as regiões performam**, comparadas com o ano anterior?

## Resultado

| Indicador | Valor |
|---|---|
| Faturamento (2007–2009) | **R$ 24 bi** |
| Lucro | **R$ 14 bi** |
| Margem | **56,8%** |
| % de devolução | **0,93%** (caindo ao longo dos anos) |
| Lojas com venda | **306** |

**O que os dados mostram**
- A **América do Norte** concentra cerca de **R$ 14 bi**, quase 6 de cada 10 reais faturados. Ásia (R$ 5,2 bi) e Europa (R$ 4,7 bi) vêm bem atrás.
- No **faturamento por loja**, a **China** lidera com folga (R$ 354 mi por loja), mais que o dobro de Alemanha e França (cerca de R$ 160 mi).
- As devoluções são baixas (**0,93%**) e caem de um ano para o outro.

---

## Como eu fiz, passo a passo

### 1. Preparei a base no SQL Server
Usei o banco público **ContosoRetailDW** (Microsoft) no SQL Server local e explorei as tabelas no SSMS. Antes de ir para o Power BI, criei **views** só com as colunas que o relatório usa:

| View | Papel |
|---|---|
| `vwSales` | fato de vendas (valor, custo, quantidade, devolução, desconto) |
| `vwLojas` | dimensão de lojas com país e continente ([`sql/vwLojas.sql`](sql/vwLojas.sql)) |
| `vwProdutos` | dimensão de produtos com marca, categoria e subcategoria |
| `vwCanal` | canal de venda |
| `vwCotacoes` | cotações de moeda do banco |

**Por que views?** O Power BI recebe uma base mais leve e com nomes claros, e a regra fica no banco, num lugar só. Na `vwLojas` usei `LEFT JOIN` com a geografia para nenhuma loja sumir por falta de país.

### 2. Importei e tratei no Power Query
Conectei o Power BI ao SQL Server em modo **Importação**, carreguei as views e ajustei os tipos de dados. Foi aqui que, mais tarde, encontrei um problema de qualidade de dados (passo 5).

### 3. Montei o modelo estrela
- A fato `vwSales` no centro, ligada a **lojas, produtos, canal e calendário**.
- Relacionamentos **1 para muitos**, com filtro em uma direção (da dimensão para a fato).
- Uma **tabela calendário** (`dCalendario`) com ano, mês e mês/ano, para a inteligência de tempo.
- Uma **tabela só de medidas** (`_Medidas`), com as medidas separadas em pastas: *Base*, *Devoluções e descontos*, *Tempo*, *Lojas* e *Câmbio*.

### 4. Escrevi as medidas em DAX e converti de dólar para real
Criei as 18 medidas pela **visualização TMDL** do Power BI Desktop, o que me deixou escrever todas como código, de uma vez, e conferi os resultados na **visualização de consulta DAX**. Todas estão em [`medidas.dax`](medidas.dax).

**Conversão US$ → R$.** A base está em dólar e a tabela de cotações do banco não tem o real. Pensei em três opções:

| Opção | Problema |
|---|---|
| Multiplicar tudo pela cotação de hoje | vendas de 2007 com dólar de hoje: número sem sentido |
| Uma cotação média única para o período | ignora que o dólar foi de 1,59 a 2,39 entre 2007 e 2009 |
| **Cotação média de cada mês (PTAX do Banco Central)** | ✅ cada venda convertida pelo dólar da época |

Fiquei com a terceira. A medida `Cotação USD/BRL` devolve a PTAX média do mês, e o faturamento é calculado **mês a mês** com `SUMX`:

```DAX
Faturamento =
SUMX (
    SUMMARIZE ( vwSales, dCalendario[Ano], dCalendario[Mês Nº] ),
    CALCULATE ( SUM ( vwSales[SalesAmount] ) ) * [Cotação USD/BRL]
)
```

**Por que `SUMX` e não só multiplicar?** Se eu multiplicasse o total do ano por uma cotação, o total sairia errado, porque cada mês tem um dólar diferente. Com o `SUMX`, cada mês é convertido pela sua cotação e só depois os meses são somados. Fiz o mesmo para custo, valor devolvido e desconto.

**Validação:** dividi o faturamento em reais pelo faturamento em dólar de cada ano. A cotação implícita ficou em **1,93 (2007), 1,84 (2008) e 1,98 (2009)**, iguais às médias anuais do Banco Central. Mantive a medida `Faturamento US$` para conferência.

Também criei medidas de **inteligência de tempo** (ano anterior, crescimento % e acumulado no ano) e de **lojas** (lojas com venda e faturamento por loja).

### 5. Encontrei e corrigi um problema de qualidade de dados
Nos gráficos por país e continente apareceu um **"(Em branco)"** de cerca de **US$ 273 milhões**: vendas que não estavam ligadas a nenhuma loja. Investiguei de trás para frente:

1. **No SQL Server:** rodei a `vwLojas` no SSMS e ela trazia as **306 lojas**. O banco estava certo.
2. **No Power Query:** revisei as *Etapas aplicadas* da consulta de lojas e achei uma etapa **"Linhas Filtradas"** que mantinha só as lojas com `Status = "On"` (ativas).
3. **Causa:** as **12 lojas fechadas** saíam da dimensão, mas as vendas que elas fizeram enquanto funcionavam continuavam na fato, agora sem loja.
4. **Correção:** removi a etapa e mantive todas as lojas. O `Status` virou atributo para filtrar no relatório, se alguém quiser ver só as ativas.
5. **Validação:** uma consulta DAX confirmou **306 lojas** e nenhum faturamento sem continente.

**Lição:** a dimensão guarda o histórico inteiro. Quem filtra é o relatório.

### 6. Desenhei o relatório
- **Identidade visual própria:** paleta vinho e terracota (`#3a001e`, `#b73437`, `#c2775e`), num **tema JSON** que aplica as cores e fontes em todos os visuais, e uma **imagem de fundo** com cabeçalho e área para os gráficos.
- **Navegação:** um **navegador de páginas** no topo e um **filtro de ano** que vale para o relatório todo.
- **Páginas:**
  - **Visão geral:** cartões de faturamento, lucro, margem e quantidade; tendência mensal; faturamento por canal, país e categoria.
  - **Produtos e devoluções:** valor e % de devolução, descontos; por mês, canal, marca e categoria.
  - **Lojas e regiões:** faturamento x ano anterior, por continente, faturamento por loja e **ranking de faturamento por país**. Comecei com um mapa (Azure Maps), mas ele não carregava bem no link público do Publicar na Web, então troquei por um gráfico de barras, que é mais fácil de comparar e funciona em qualquer navegador.
- Cada página tem a fonte dos dados no rodapé e deixa claro que os valores estão em R$.

### 7. Publiquei
Publiquei no **meu workspace pessoal** do Power BI Service, numa conta separada da corporativa. Em seguida usei **Publicar na Web** para gerar um link público e incorporei o relatório no meu portfólio com um `iframe`.

---

## O que eu aprendi
- **Validar cada camada** (SQL → Power Query → DAX) é o jeito mais rápido de achar a origem de um erro.
- **Conversão de moeda é regra de negócio**: precisa ser decidida e explicada, não só aplicada.
- Medidas como **código** (TMDL) são mais fáceis de revisar e versionar no GitHub.

## Próximos passos
- Trocar a cotação fixa na medida por uma **tabela de cotações** carregada da API do Banco Central.
- Uma página de **clientes e produtos** com curva ABC.

## Ferramentas
SQL Server (SSMS, views) · Power BI Desktop (Power Query, modelagem estrela, DAX, TMDL, consulta DAX) · Power BI Service (Publicar na Web) · IA generativa como copiloto na formatação e na documentação.

---
**Iago França** · Analista de Dados & BI · [iagoafr.github.io](https://iagoafr.github.io)
