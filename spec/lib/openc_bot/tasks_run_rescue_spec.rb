# frozen_string_literal: true

require "spec_helper"
require "json"
require "rake"
require "tempfile"

load File.expand_path("../../../lib/openc_bot/tasks.rb", __dir__)

RSpec.describe "#log_bot_run_task_rescue" do
  let(:logger) { instance_double("Logger", warn: nil, error: nil) }
  let(:start_at) { Time.utc(2026, 12, 8, 6, 0, 0) }
  let(:now) { start_at + 1.5 }
  let(:bot_name) { "us_ma_companies_fetcher" }
  let(:bot_run_id) { "123_us_ma_companies_fetcher" }

  before { allow(Time).to receive(:now).and_return(now) }

  it "logs run_skip at warn level without ok when the process lock is held" do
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

    expect(logger).to have_received(:warn) do |line|
      payload = JSON.parse(line)
      expect(payload).to include(
        "event" => "run_skip",
        "service" => "run2_task",
        "skipped" => true,
        "reason" => "process_lock",
      )
      expect(payload).not_to have_key("ok")
      expect(payload).not_to have_key("lock_age_s")
    end
    expect(logger).not_to have_received(:error)
  end

  it "includes lock_age_s when the PID file exists" do
    Tempfile.create("us_ma_companies_fetcher-bot-run") do |file|
      allow(File).to receive(:mtime).with(file.path).and_return(now - 3600)
      error = RuntimeError.new("Already running #{file.path}")

      log_bot_run_task_rescue(
        logger,
        skip_service: "run2_task",
        error_service: "run_task",
        bot_name: bot_name,
        bot_run_id: bot_run_id,
        start_at: start_at,
        error: error,
      )

      expect(logger).to have_received(:warn) do |line|
        payload = JSON.parse(line)
        expect(payload).to include(
          "event" => "run_skip",
          "service" => "run2_task",
          "skipped" => true,
          "reason" => "process_lock",
          "lock_age_s" => 3600,
        )
        expect(payload).not_to have_key("ok")
      end
      expect(logger).not_to have_received(:error)
    end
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
    expect(logger).not_to have_received(:warn)
  end
end