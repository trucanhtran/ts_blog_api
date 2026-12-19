class CreateTopics < ActiveRecord::Migration[8.1]
  def change
    create_table :topics do |t|
      t.string :slug, null: false
      t.string :name, null: false
      t.integer :position, null: false, default: 0

      t.timestamps
    end

    add_index :topics, :slug, unique: true
    add_reference :posts, :topic, foreign_key: true, null: true
  end
end
