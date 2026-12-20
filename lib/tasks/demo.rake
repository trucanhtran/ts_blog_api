namespace :demo do
  desc "Create demo users, notes, likes and comments from DEMO_FILE (default db/demo/demo.yml). " \
       "Needs DEMO_PASSWORD; local image names are read from DEMO_IMAGES_DIR."
  task seed: :environment do
    counts = DemoData.seed!(
      file: ENV.fetch("DEMO_FILE", Rails.root.join("db/demo/demo.yml").to_s),
      password: ENV["DEMO_PASSWORD"],
      images_dir: ENV["DEMO_IMAGES_DIR"]
    )
    puts "demo:seed created #{counts.to_h}"
  rescue DemoData::Error => e
    abort "demo:seed: #{e.message}"
  end

  desc "Delete every demo account (@example.com) with its notes, images, likes and comments. " \
       "Needs CONFIRM=delete-demo-data."
  task cleanup: :environment do
    abort "demo:cleanup: set CONFIRM=delete-demo-data to delete #{DemoData.demo_users.count} demo users" unless ENV["CONFIRM"] == "delete-demo-data"

    counts = DemoData.cleanup!
    puts "demo:cleanup deleted #{counts.to_h}"
  end
end
