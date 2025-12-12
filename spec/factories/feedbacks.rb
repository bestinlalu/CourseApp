FactoryBot.define do
  factory :feedback do
    association :course
    association :student
    rating { 4 }
    comment { "Nice course" }
  end
end
