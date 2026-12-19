# Uploaded images come from users: only let libvips use its well-tested loaders.
# https://www.libvips.org/2022/05/28/What's-new-in-8.13.html (block_untrusted)
Rails.application.config.after_initialize do
  Vips.block_untrusted(true) if defined?(Vips) && Vips.respond_to?(:block_untrusted)
end
