# Vendas Contoso · SQL Server + Power BI

Dashboard de vendas de um varejo global de eletrônicos (2007–2009), construído do banco **ContosoRetailDW** no SQL Server até um relatório de 3 páginas no Power BI, com valores convertidos para **reais**.

🔗 **[Abrir o relatório interativo](https://app.powerbi.com/view?r=eyJrIjoiNTIxMmQ5MDEtM2MzNC00NGEzLWFlYzgtMTE2NTllOTRkMTY5IiwidCI6IjJjY2NjNTE4LWUxNjUtNDE0NC1hYWQ0LTRlNWMxZjYwMjJlMiJ9)** · também disponível no meu [portfólio](https://iagoafr.github.io/#projetos).

## O problema

Responder, em poucos cliques, a três perguntas de negócio:

1. **Como as vendas evoluíram** e de onde vem o faturamento (canal, país, categoria)?
2. **Quanto as devoluções e os descontos custam** e onde estão concentrados?
3. **Como as lojas e as regiões performam**, comparando com o ano anterior?

## Resultado

| Indicador | Valor |
|---|---|
| Faturamento (2007–2009) | **R$ 24 bi** |
| Lucro | **R$ 14 bi** |
| Margem | **56,8%** |
| % de devolução | **0,93%** (em queda ao longo dos anos) |
| Lojas com venda | **306** |

## Como eu construí

### 1. Camada SQL (SQL Server)
Escrevi views no banco para entregar ao Power BI só o que o relatório usa: `vwSales` (fato), `vwLojas`, `vwProdutos`, `vwCanal` e `vwCotacoes`.
Exemplo: [`sql/vwLojas.sql`](sql/vwLojas.sql).

### 2. Modelo (Power BI)
- **Modelo estrela:** a fato de vendas ligada a lojas, produtos, canal e uma tabela calendário.
- **Tabela de medidas** organizada por pastas (Base, Devoluções e descontos, Tempo, Lojas, Câmbio).
- **Inteligência de tempo:** ano anterior, crescimento % e acumulado no ano.

### 3. Conversão de dólar para real
A base está em US$ e a tabela de cotações do banco não tem o real. Por isso usei a **cotação média mensal PTAX do Banco Central** de 2007 a 2009 e converti **mês a mês**: as vendas de cada mês são multiplicadas pela cotação daquele mês. Usar a cotação de hoje para vendas de 2007 distorceria os números.

```DAX
Faturamento =
SUMX (
    SUMMARIZE ( vwSales, dCalendario[Ano], dCalendario[Mês Nº] ),
    CALCULATE ( SUM ( vwSales[SalesAmount] ) ) * [Cotação USD/BRL]
)
```

Validei o resultado: a cotação implícita ficou em 1,93 (2007), 1,84 (2008) e 1,98 (2009), iguais às médias anuais do Banco Central. Todas as medidas estão em [`medidas.dax`](medidas.dax).

### 4. Qualidade de dados: vendas sem loja
Os gráficos de país e continente mostravam um **"(Em branco)"** de cerca de US$ 273 milhões. Investiguei e vi que a view estava certa (306 lojas), mas um filtro no Power Query mantinha só as lojas **ativas**. As 12 lojas **fechadas** saíam da dimensão, e as vendas que elas fizeram enquanto funcionavam ficavam sem loja.

**Correção:** mantive todas as lojas na dimensão e deixei o `Status` como atributo para filtrar no relatório. A dimensão não deve perder o histórico; quem filtra é o relatório.

### 5. Relatório
- **Visão geral:** faturamento, lucro, margem e quantidade; tendência mensal, canal, país e categoria.
- **Produtos e devoluções:** valor e % de devolução, desconto; por mês, canal, marca e categoria.
- **Lojas e regiões:** faturamento x ano anterior, continente, faturamento por loja e mapa (Azure Maps).
- Menu de navegação, filtro de ano, tema e fundo próprios.


## Ferramentas
SQL Server · Power BI (Power Query, DAX, modelagem estrela, Azure Maps) · IA generativa como copiloto na formatação e na documentação.

---
**Iago França** · Analista de Dados & BI · [iagoafr.github.io](https://iagoafr.github.io)
