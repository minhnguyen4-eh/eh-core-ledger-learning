class EhLeavePolicy < ApplicationRecord
  belongs_to :leave_category
  belongs_to :organisation
end
