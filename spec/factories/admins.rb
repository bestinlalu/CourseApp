FactoryBot.define do
  factory :admin do
    username { "admin" }
    password { "changeme123" }
    name { "admin" }
    email { "admin@example.com" }
  end
end