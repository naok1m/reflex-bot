defmodule MeuBot.Commands do
  @moduledoc """
  Implementação dos comandos do bot. Cada função pública corresponde a um
  comando e devolve o texto que será enviado no Discord.
  """

  alias MeuBot.Store

  @conselho_url "https://api.adviceslip.com/advice"

  def conselho do
    with {:ok, resposta} <- HTTPoison.get(@conselho_url),
         {:ok, dados} <- Jason.decode(resposta.body) do
      "💡 " <> dados["slip"]["advice"]
    else
      _erro -> "Não consegui buscar um conselho agora 😢"
    end
  end

  @clima_url "https://wttr.in/"

  def clima(cidade) do
    url = @clima_url <> URI.encode(cidade) <> "?format=j1&lang=pt"

    with {:ok, %HTTPoison.Response{status_code: 200, body: body}} <-
           HTTPoison.get(url, [], recv_timeout: 10_000),
         {:ok, %{"current_condition" => [atual | _]}} <- Jason.decode(body) do
      formatar_clima(cidade, atual)
    else
      _erro -> "Não consegui encontrar o clima de #{cidade} 😢"
    end
  end

  defp formatar_clima(cidade, atual) do
    "🌤️ Clima em #{cidade}: #{atual["temp_C"]}°C " <>
      "(sensação de #{atual["FeelsLikeC"]}°C), #{descricao_clima(atual)}, " <>
      "umidade de #{atual["humidity"]}%"
  end

  defp descricao_clima(%{"lang_pt" => [%{"value" => descricao} | _]}), do: descricao
  defp descricao_clima(%{"weatherDesc" => [%{"value" => descricao} | _]}), do: descricao
  defp descricao_clima(_atual), do: "sem descrição"

  @conv_url "https://economia.awesomeapi.com.br/json/last/"

  def conv(valor, de, para) do
    de = String.upcase(de)
    para = String.upcase(para)

    with {:ok, quantia} <- ler_valor(valor),
         {:ok, cotacao} <- buscar_cotacao(de, para) do
      "💱 #{formatar_numero(quantia)} #{de} = #{formatar_numero(quantia * cotacao)} #{para} " <>
        "(cotação: #{formatar_numero(cotacao, 4)})"
    else
      {:error, :valor_invalido} -> "Valor inválido: #{valor}. Use algo como 100 ou 99,90"
      {:error, :cotacao_indisponivel} -> "Não consegui converter #{de} para #{para} 😢"
    end
  end

  defp ler_valor(texto) do
    case texto |> String.replace(",", ".") |> Float.parse() do
      {numero, ""} when numero > 0 -> {:ok, numero}
      _ -> {:error, :valor_invalido}
    end
  end

  defp buscar_cotacao(de, para) do
    chave = de <> para

    with {:ok, %HTTPoison.Response{status_code: 200, body: body}} <-
           HTTPoison.get(@conv_url <> de <> "-" <> para),
         {:ok, %{^chave => %{"bid" => bid}}} <- Jason.decode(body),
         {cotacao, _resto} <- Float.parse(bid) do
      {:ok, cotacao}
    else
      _erro -> {:error, :cotacao_indisponivel}
    end
  end

  defp formatar_numero(numero, casas \\ 2) do
    numero
    |> :erlang.float_to_binary(decimals: casas)
    |> String.replace(".", ",")
  end

  @geocoding_url "https://geocoding-api.open-meteo.com/v1/search"
  @feriados_url "https://date.nager.at/api/v3/NextPublicHolidays/"
  @max_feriados 3

  def feriado(cidade) do
    with {:ok, local} <- buscar_local(cidade),
         {:ok, feriados} <- buscar_feriados(local["country_code"]) do
      formatar_feriados(local, feriados)
    else
      {:error, :cidade_nao_encontrada} -> "Não encontrei a cidade #{cidade} 🤔"
      {:error, :feriados_indisponiveis} -> "Não consegui buscar os feriados desse país 😢"
    end
  end

  # API 1 (Open-Meteo Geocoding): cidade -> local com código do país
  defp buscar_local(cidade) do
    params = %{name: cidade, count: 1, language: "pt"}

    with {:ok, %HTTPoison.Response{status_code: 200, body: body}} <-
           HTTPoison.get(@geocoding_url, [], params: params),
         {:ok, %{"results" => [%{"country_code" => codigo} = local | _]}}
         when is_binary(codigo) <- Jason.decode(body) do
      {:ok, local}
    else
      _erro -> {:error, :cidade_nao_encontrada}
    end
  end

  # API 2 (Nager.Date): código do país -> próximos feriados
  defp buscar_feriados(codigo_pais) do
    with {:ok, %HTTPoison.Response{status_code: 200, body: body}} <-
           HTTPoison.get(@feriados_url <> codigo_pais),
         {:ok, [_ | _] = feriados} <- Jason.decode(body) do
      {:ok, feriados}
    else
      _erro -> {:error, :feriados_indisponiveis}
    end
  end

  defp formatar_feriados(local, feriados) do
    lista =
      feriados
      |> Enum.take(@max_feriados)
      |> Enum.map(&formatar_feriado/1)
      |> Enum.join("\n")

    "📅 Próximos feriados em #{local["country"]} (#{local["name"]}):\n" <> lista
  end

  defp formatar_feriado(%{"date" => data, "localName" => nome}) do
    "• #{formatar_data(data)} – #{nome}"
  end

  defp formatar_data(data_iso) do
    case Date.from_iso8601(data_iso) do
      {:ok, data} -> Calendar.strftime(data, "%d/%m/%Y")
      _erro -> data_iso
    end
  end

  def lembrar(user_id, texto) do
    :ok = Store.adicionar(user_id, texto)
    "📝 Anotado! Vou me lembrar disso!"
  end

  def lembretes(user_id) do
    case Store.listar(user_id) do
      [] -> "Você ainda não tem anotações. Use !lembrar <texto>"
      anotacoes -> "🗒️ Suas anotações:\n" <> formatar_anotacoes(anotacoes)
    end
  end

  defp formatar_anotacoes(anotacoes) do
    anotacoes
    |> Enum.with_index(1)
    |> Enum.map(fn {anotacao, numero} -> "#{numero}. #{anotacao}" end)
    |> Enum.join("\n")
  end
end
