defmodule AttioTwentyCostFitTest do
  use ExUnit.Case
  alias AttioTwentyCostFit, as: A
  alias AttioTwentyCostFit.Need

  test "a small team fits Attio Free and self-hosted Twenty at no cost" do
    {:ok, q} = A.price(%Need{seats: 3, records: 20_000})
    assert q.attio.name == "Attio Free" and q.attio.cost == 0
    assert q.twenty.name == "Twenty self-hosted Free" and q.twenty.cost == 0
  end

  test "seat and record caps move Attio up a plan" do
    {:ok, a} = A.price(%Need{seats: 6, records: 20_000})
    assert a.attio.name == "Attio Plus"
    # 6 seats x $35 x 12 months
    assert a.attio.cost == 6 * 35 * 12
    {:ok, b} = A.price(%Need{seats: 6, records: 300_000})
    assert b.attio.name == "Attio Pro"
    {:ok, c} = A.price(%Need{seats: 11})
    assert c.attio.name == "Attio Pro"
  end

  test "custom objects need Attio Pro but not a paid Twenty tier" do
    {:ok, q} = A.price(%Need{seats: 2, custom_objects: true})
    assert q.attio.name == "Attio Pro"
    assert q.twenty.name == "Twenty self-hosted Free"
  end

  test "cloud and SSO choose the hosted tiers" do
    {:ok, c} = A.price(%Need{seats: 4, cloud: true, annual: false, months: 3})
    assert c.twenty.name == "Twenty Cloud Pro"
    assert c.twenty.cost == 4 * 12 * 3
    {:ok, s} = A.price(%Need{seats: 4, sso: true})
    assert s.twenty.name == "Twenty Cloud Organization"
    assert s.twenty.cost == 4 * 19 * 12
    assert s.attio.note =~ "not stated"
  end

  test "over a million records has no listed Attio plan" do
    {:ok, q} = A.price(%Need{seats: 1, records: 2_000_000})
    assert q.attio.status == :none
  end

  test "load time uses one record per Attio call and batches of 60 on Twenty" do
    {:ok, q} = A.price(%Need{seats: 1, load: 12_000})
    assert q.load.attio_calls == 12_000
    assert q.load.attio_seconds == 480
    assert q.load.twenty_calls == 200
    assert q.load.twenty_minutes_docs == 2
    assert q.load.twenty_minutes_table == %{pro: 4, organization: 2}
    assert A.price(%Need{seats: 1}) |> elem(1) |> Map.get(:load) == nil
  end

  test "validation" do
    assert {:error, _} = A.price(%Need{seats: 0})
    assert {:error, _} = A.price(%Need{seats: 1, load: -5})
    assert {:error, _} = A.price(%Need{seats: 1, months: 0})
  end

  test "report names the source and what it does not state" do
    {:ok, q} = A.price(%Need{seats: 2, records: 10, load: 120})
    text = A.render(q)
    assert text =~ "attio-vs-twenty"
    assert text =~ "not stated"
    assert text =~ "60 records a call"
  end
end
