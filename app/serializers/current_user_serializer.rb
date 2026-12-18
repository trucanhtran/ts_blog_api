# The signed-in user's own account, including private fields.
class CurrentUserSerializer < UserSerializer
  attributes :email
end
