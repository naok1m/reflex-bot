defmodule MeuBot.Store do
  @moduledoc """
  GenServer que mantém em memória as anotações de cada usuário e as
  persiste em um arquivo JSON local.

  Formato do estado (e do arquivo):

      %{"id_do_usuario" => ["anotação 1", "anotação 2"]}
  """

  use GenServer

  require Logger

  @arquivo "lembretes.json"

  # --- API pública (roda no processo de quem chama) ---

  def start_link(_opts) do
    GenServer.start_link(__MODULE__, @arquivo, name: __MODULE__)
  end

  def adicionar(user_id, texto) do
    GenServer.call(__MODULE__, {:adicionar, to_string(user_id), texto})
  end

  def listar(user_id) do
    GenServer.call(__MODULE__, {:listar, to_string(user_id)})
  end

  # --- Callbacks (rodam dentro do processo do GenServer) ---

  @impl true
  def init(arquivo) do
    {:ok, %{arquivo: arquivo, dados: carregar(arquivo)}}
  end

  @impl true
  def handle_call({:adicionar, user_id, texto}, _from, estado) do
    novos_dados = Map.update(estado.dados, user_id, [texto], &(&1 ++ [texto]))
    salvar(estado.arquivo, novos_dados)
    {:reply, :ok, %{estado | dados: novos_dados}}
  end

  def handle_call({:listar, user_id}, _from, estado) do
    {:reply, Map.get(estado.dados, user_id, []), estado}
  end

  # --- Leitura e gravação do arquivo ---

  defp carregar(arquivo) do
    with {:ok, conteudo} <- File.read(arquivo),
         {:ok, dados} when is_map(dados) <- Jason.decode(conteudo) do
      dados
    else
      {:error, :enoent} ->
        %{}

      erro ->
        Logger.warning("Não consegui ler #{arquivo} (#{inspect(erro)}); começando vazio.")
        %{}
    end
  end

  defp salvar(arquivo, dados) do
    dados
    |> Jason.encode!(pretty: true)
    |> then(&File.write!(arquivo, &1))
  end
end
