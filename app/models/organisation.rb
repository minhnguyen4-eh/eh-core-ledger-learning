class Organisation < ApplicationRecord
  has_many :members
  has_many :leave_categories
  has_many :eh_leave_policies
  has_many :eh_leave_tiers
  has_many :eh_leave_policy_assignments
end
