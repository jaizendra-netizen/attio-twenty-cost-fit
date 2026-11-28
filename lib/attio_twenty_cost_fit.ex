defmodule AttioTwentyCostFit do
  @moduledoc """
  Seat, record and API-load arithmetic for the OneGTMLab comparison
  https://www.onegtmlab.dev/tool-directory/compare/attio-vs-twenty
  (page verified 25 Oct 2026, read again 28 Nov 2026).

  Every figure is what that page states. Where the page is silent the value is `nil`
  and the report prints "not stated".
  """

  @source "https://www.onegtmlab.dev/tool-directory/compare/attio-vs-twenty"
  @read "page verified 25 Oct 2026, read 28 Nov 2026"

  # Attio: price per user a month (monthly billing, annual billing), seat and record caps, custom objects.
  @attio [
    %{name: "Attio Free", monthly: 0, annual: 0, seats: 3, records: 50_000, custom_objects: false},
    %{name: "Attio Plus", monthly: 44, annual: 35, seats: 10, records: 250_000, custom_objects: false},
    %{name: "Attio Pro", monthly: 99, annual: 79, seats: :unlimited, records: 1_000_000, custom_objects: true}
  ]

  # Twenty: unlimited seats on every cloud plan, custom objects on every plan, no record cap stated.
  # api_per_min_table is the pricing table; the API docs say 100 a minute on both.
  @twenty [
    %{name: "Twenty self-hosted Free", monthly: 0, annual: 0, hosted: :self, sso: false, api_per_min_table: nil},
    %{name: "Twenty Cloud Pro", monthly: 12, annual: 9, hosted: :cloud, sso: false, api_per_min_table: 50},
    %{name: "Twenty Cloud Organization", monthly: 25, annual: 19, hosted: :cloud, sso: true, api_per_min_table: 100}
  ]

  @attio_writes_per_second 25
  @twenty_batch 60
  @twenty_docs_per_min 100

  defmodule Need do
    @moduledoc "What you need: seats, records held, custom objects, SSO, records to load, billing."
    defstruct seats: 1, records: 0, custom_objects: false, sso: false, cloud: false, load: 0, annual: true, months: 1
  end

  def source, do: @source
  def read, do: @read

  def validate(%Need{} = n) do
    cond do
      not (is_integer(n.seats) and n.seats > 0) -> {:error, "seats must be a positive integer"}
      not (is_integer(n.records) and n.records >= 0) -> {:error, "records must be 0 or more"}
      not (is_integer(n.load) and n.load >= 0) -> {:error, "load must be 0 or more"}
      not (is_integer(n.months) and n.months > 0) -> {:error, "months must be positive"}
      true -> :ok
    end
  end

  defp months_paid(%Need{annual: true}), do: 12
  defp months_paid(%Need{months: m}), do: m
  defp rate(plan, %Need{annual: true}), do: plan.annual
  defp rate(plan, _), do: plan.monthly

  @doc "Cheapest Attio plan whose seat cap, record cap and custom-object support cover the job."
  def attio_plan(%Need{} = n) do
    case Enum.find(@attio, &attio_fits?(&1, n)) do
      nil ->
        %{status: :none, note: "needs Enterprise: a custom quote, not in the page's tables"}

      plan ->
        m = months_paid(n)
        %{status: :ok, name: plan.name, months: m, cost: rate(plan, n) * n.seats * m,
          note: if(n.sso, do: "SSO for Attio: not stated on the page", else: nil)}
    end
  end

  defp attio_fits?(plan, n) do
    (plan.seats == :unlimited or plan.seats >= n.seats) and plan.records >= n.records and
      (not n.custom_objects or plan.custom_objects)
  end

  @doc "Cheapest Twenty plan. Self-hosted Free is skipped when `cloud: true`; SSO needs Organization."
  def twenty_plan(%Need{} = n) do
    plan =
      Enum.find(@twenty, fn p ->
        (not n.cloud or p.hosted == :cloud) and (not n.sso or p.sso)
      end)

    m = months_paid(n)

    %{status: :ok, name: plan.name, months: m, cost: rate(plan, n) * n.seats * m,
      note:
        cond do
          plan.hosted == :self -> "you run the servers; the cost of that infrastructure is not stated"
          n.records > 0 -> "record cap: not stated on the page"
          true -> nil
        end}
  end

  @doc "Calls and time to load `load` records through each API at the published limits."
  def load_time(%Need{load: 0}), do: nil

  def load_time(%Need{load: load}) do
    attio_calls = load
    twenty_calls = ceil_div(load, @twenty_batch)

    %{attio_calls: attio_calls, attio_seconds: ceil_div(attio_calls, @attio_writes_per_second),
      twenty_calls: twenty_calls,
      twenty_minutes_docs: ceil_div(twenty_calls, @twenty_docs_per_min),
      twenty_minutes_table: %{pro: ceil_div(twenty_calls, 50), organization: ceil_div(twenty_calls, 100)}}
  end

  def ceil_div(a, b), do: div(a + b - 1, b)

  def price(%Need{} = n) do
    with :ok <- validate(n) do
      {:ok, %{source: @source, read: @read, attio: attio_plan(n), twenty: twenty_plan(n), load: load_time(n)}}
    end
  end

  def render(q) do
    [
      "Source: #{q.source} (#{q.read})",
      "",
      render_plan(q.attio),
      render_plan(q.twenty)
    ]
    |> Kernel.++(render_load(q.load))
    |> Enum.join("\n")
  end

  defp render_plan(%{status: :ok} = p) do
    line = "#{p.name}: $#{p.cost} for #{p.months} months"
    if p.note, do: line <> " (" <> p.note <> ")", else: line
  end

  defp render_plan(%{status: :none, note: note}), do: "No listed plan: " <> note

  defp render_load(nil), do: []

  defp render_load(l) do
    [
      "",
      "Load: Attio takes one record a call, so #{l.attio_calls} calls, about #{l.attio_seconds} s at 25 writes a second.",
      "Twenty takes up to 60 records a call, so #{l.twenty_calls} calls: about #{l.twenty_minutes_docs} min at the docs' 100 a minute, " <>
        "#{l.twenty_minutes_table.pro} min at the pricing table's 50 (Pro), #{l.twenty_minutes_table.organization} min at 100 (Organization)."
    ]
  end

  # ---- command line ----

  def main(argv) do
    {opts, _, bad} =
      OptionParser.parse(argv,
        strict: [seats: :integer, records: :integer, load: :integer, months: :integer,
                 custom_objects: :boolean, sso: :boolean, cloud: :boolean, annual: :boolean, monthly: :boolean]
      )

    if bad != [] do
      IO.puts(:stderr, "usage: attio-twenty-cost-fit --seats N [--records N] [--custom-objects] [--sso] [--cloud] [--load N] [--monthly [--months N]]")
      System.halt(2)
    end

    need = %Need{
      seats: opts[:seats] || 1, records: opts[:records] || 0, load: opts[:load] || 0,
      custom_objects: opts[:custom_objects] || false, sso: opts[:sso] || false, cloud: opts[:cloud] || false,
      annual: not (opts[:monthly] || false), months: opts[:months] || 1
    }

    case price(need) do
      {:ok, q} -> IO.puts(render(q))
      {:error, msg} -> IO.puts(:stderr, "error: " <> msg); System.halt(2)
    end
  end
end
