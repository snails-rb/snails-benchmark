# App environment — the environment-dependent wiring, run once at boot.
#
# Settings (values) are in config/application.rb; this file decides what to
# wire for the current mode: the logger settings, the job queue adapter, the
# mailer provider, and the boot settings below. It is app-owned — sync never
# rewrites it.
#
# Reopening `Snails::Main` here replaces the default entry behavior: boot
# requires this file last, so the last definition wins.
#
#   module Snails
#     module Main
#       def self.dispatch(req, res)
#         # ... the app's own pipeline
#       end
#     end
#   end

# Boot settings — read them at call time; never capture one into a load-time
# constant.
#
# SNAILS_ENV (development|test|staging|production) is read on first use.
# The process zone: stored UTC instants present in this zone, and the app
# reads it back as `Snails.app.time_zone`. An unknown name raises here, so a
# typo fails at boot instead of leaving the process in UTC.
Snails.time_zone = "UTC"

# Signing key — `Snails.app.secret_key_base` is the standard reader. Its
# source is the deployment's SECRET_KEY_BASE, and a missing value raises.
# If this app signs tokens, read it here so a missing key fails at boot:
#
#   Snails.app.secret_key_base

# Logging — every call writes a local line (stderr by default, tagged with
# the request id while a request runs) and, once a transport is set, a
# structured record that the job stack delivers to the destination in
# batches. Without a level the mode decides: development writes debug,
# every other mode writes info and above. There is no level env variable —
# set the slots here.
#
# The benchmark's second profile turns logging off without editing this file:
# SNAILS_LOG_LEVEL=fatal silences the per-request record. Unset leaves the
# mode's default (info in production). Written with the env var so one image
# serves both profiles, the same way RAILS_LOG_LEVEL does for the Rails app.
log_level = ENV["SNAILS_LOG_LEVEL"]
Snails.logger.level = log_level.to_sym if !log_level.nil? && log_level.length > 0
# Snails.logger.output           = $stdout
# Snails.logger.formatter        = MyFormatter.new
# Snails.logger.record_formatter = MyRecordFormatter.new
# Snails.logger.progname         = "myapp"
#
# Remote delivery stays off until a transport is set; the core ships an
# OTLP/HTTP one. Its endpoint is the receiver's base address — the transport
# appends the logs path itself. Endpoint and token are app-owned and come
# from the environment — never write their values into this file:
#
#   Snails.logger.host_name = "api-1"
#   Snails.logger.transport = Snails::Logger::OTLPTransport.new(
#     endpoint: ENV.fetch("OTLP_ENDPOINT"),
#     token: ENV.fetch("OTLP_TOKEN")
#   )

# Tracing — the benchmark's tracing profile. The normal image leaves it off;
# `SNAILS_TRACE_MODE=buffer` (the tracing benchmark) turns spans on and uses a
# local no-op transport so the measurement covers span creation and buffering,
# not an external OTLP receiver.
trace_mode = ENV["SNAILS_TRACE_MODE"].to_s
if !trace_mode.empty? && Snails.respond_to?(:tracer)
  class BenchTraceTransport
    def deliver(spans)
    end

    def after_fork
    end
  end

  Snails.tracer.transport = BenchTraceTransport.new
  rate = ENV["SNAILS_TRACE_SAMPLE_RATE"].to_s
  Snails.tracer.sample_rate = rate.empty? ? 1.0 : rate.to_f
end

# Job queue — in-process by default; any class with the adapter interface
# can be selected here (`snails-core/active_job/base.rb`).
ActiveJob.queue_adapter = ActiveJob::ProcessQueue

# Mail delivery — register a provider here, or CaptureMethod to collect
# without sending. A delivery with nothing registered raises.
# In test mode the harness captures deliveries into tmp/mail-capture.jsonl
# instead of sending.
# ActionMailer::Base.delivery_method = MyProvider
ActionMailer::Base.delivery_method = ActionMailer::DeliveryLog if Snails.env.test?
