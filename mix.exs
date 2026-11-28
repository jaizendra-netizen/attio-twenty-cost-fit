defmodule AttioTwentyCostFit.MixProject do
  use Mix.Project

  @site "https://www.onegtmlab.dev/tool-directory/compare/attio-vs-twenty"
  @repo "https://github.com/jaizendra-netizen/attio-twenty-cost-fit"

  def project do
    [
      app: :attio_twenty_cost_fit,
      version: "1.0.0",
      elixir: "~> 1.14",
      start_permanent: false,
      deps: [{:ex_doc, "~> 0.34", only: :dev, runtime: false}],
      docs: [main: "readme", extras: ["README.md"], source_url: @repo, homepage_url: @site],
      description:
        "Elixir CLI: cheapest Attio plan beside Twenty (cloud or self-hosted) for your seats, records and custom objects, plus API calls and time to load records, from the published rules on the OneGTMLab comparison page.",
      package: [
        licenses: ["MIT"],
        files: ~w(lib bin test mix.exs README.md LICENSE),
        links: %{"GitHub" => @repo, "Website" => @site}
      ]
    ]
  end

  def application, do: [extra_applications: [:logger]]
end
