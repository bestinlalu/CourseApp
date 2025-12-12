FactoryBot.define do
  factory :student do
    username { Faker::Internet.unique.username(specifier: 6..10) }
    password { "secret123" }
    name     { Faker::Name.name }
    address  { Faker::Address.full_address }
    email    { Faker::Internet.unique.email }
    phone_number { "919-555-1234" }
  end
end

