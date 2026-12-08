# frozen_string_literal: true

require "spec_helper"
require "json"
require "rake"

load File.expand_path("../../../lib/openc_bot/tasks.rb", __dir__)

RSpec.describe "#log_bot_run_task_rescue" do
  let(:logger) { instance_double("Logger", info: nil, error: nil) }
  let(:start_at) { Time.utc(2026, 12, 8, 6, 0, 0) }
  let(:bot_name) { "us_ma_companies_fetcher" }
  let(:bot_run_id) { "123_us_ma_companies_fetcher" }

  before { allow(Time).to receive(:now).and_return(start_at + 1.5) }

  it "logs run_skip when the process lock is held" do
    error = RuntimeError.new("Already running /oc/pids/external_bots/us_ma_companies_fetcher-bot:run")

    log_bot_run_task_rescue(
      logger,
      skip_service: "run2_task",
      error_service: "run_task",
      bot_name: bot_name,
      bot_run_id: bot_run_id,
      start_at: start_at,
      error: error,
    )

    expect(logger).to have_received(:info) do |line|
      payload = JSON.parse(line)
      expect(payload).to include(
        "event" => "run_skip",
        "service" => "run2_task",
        "ok" => true,
        "reason" => "process_lock",
      )
    end
    expect(logger).not_to have_received(:error)
  end

  it "logs run_error for a real failure" do
    error = RuntimeError.new("fetch_data_error: timeout")

    log_bot_run_task_rescue(
      logger,
      skip_service: "run2_task",
      error_service: "run_task",
      bot_name: bot_name,
      bot_run_id: bot_run_id,
      start_at: start_at,
      error: error,
    )

    expect(logger).to have_received(:error) do |line|
      payload = JSON.parse(line)
      expect(payload).to include("event" => "run_error", "service" => "run_task", "ok" => false)
    end
    expect(logger).not_to have_received(:info)
  end
end