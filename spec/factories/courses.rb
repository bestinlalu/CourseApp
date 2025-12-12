FactoryBot.define do
  factory :course do
    title { "Algorithms" }
    instructor_name { "Prof A" }
    description { "Intro to algorithms" }
    schedule { "Mon/Wed 2–4pm" }
    capacity { 2 }
    waitlist_capacity { 1 }
  end
end
