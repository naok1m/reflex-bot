defmodule MeuBot.Consumer do
  use Nostrum.Consumer

  alias MeuBot.Commands
  alias Nostrum.Api.Message

  # Ignora mensagens enviadas por bots (inclusive o próprio), evitando loops.
  def handle_event({:MESSAGE_CREATE, %{author: %{bot: true}}, _ws_state}), do: :noop

  def handle_event({:MESSAGE_CREATE, msg, _ws_state}) do
    msg.content
    |> String.split()
    |> despachar(msg)
    |> responder(msg)
  end

  # --- Despacho de comandos via pattern matching na lista de palavras ---

  defp despachar(["!conselho"], _msg), do: Commands.conselho()

  defp despachar(["!clima"], _msg), do: "Uso: !clima <cidade>"
  defp despachar(["!clima" | cidade], _msg), do: Commands.clima(Enum.join(cidade, " "))

  defp despachar(["!conv", valor, de, para], _msg), do: Commands.conv(valor, de, para)
  defp despachar(["!conv" | _], _msg), do: "Uso: !conv <valor> <moeda_origem> <moeda_destino>"

  defp despachar(["!feriado"], _msg), do: "Uso: !feriado <cidade>"
  defp despachar(["!feriado" | cidade], _msg), do: Commands.feriado(Enum.join(cidade, " "))

  defp despachar(["!lembrar"], _msg), do: "Uso: !lembrar <texto>"

  defp despachar(["!lembrar" | texto], msg),
    do: Commands.lembrar(msg.author.id, Enum.join(texto, " "))

  defp despachar(["!lembretes"], msg), do: Commands.lembretes(msg.author.id)

  defp despachar(_palavras, _msg), do: :ignorar

  # --- Envio da resposta ---

  defp responder(:ignorar, _msg), do: :noop
  defp responder(texto, msg) when is_binary(texto), do: Message.create(msg.channel_id, texto)
end
