FactoryBot.define do
  factory :leave_balance do
    member { nil }
    leave_category { nil }
    accrued_amount { "9.99" }
    unit_type { "MyString" }
  end
end
