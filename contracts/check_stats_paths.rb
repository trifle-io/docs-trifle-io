# frozen_string_literal: true

require 'digest'
require 'json'

workspace = File.expand_path('../..', __dir__)
canonical = File.read(File.join(__dir__, 'stats-paths-v1.json'))
JSON.parse(canonical)
copies = %w[
  trifle-stats/spec/fixtures/stats-paths-v1.json
  trifle_stats/test/fixtures/stats-paths-v1.json
  trifle_stats_go/testdata/stats-paths-v1.json
  trifle/assets/test/fixtures/stats-paths-v1.json
]
copies.each do |path|
  raise "Contract fixture differs: #{path}" unless File.read(File.join(workspace, path)) == canonical
end
puts "All #{copies.length + 1} fixtures match: #{Digest::SHA256.hexdigest(canonical)}"
