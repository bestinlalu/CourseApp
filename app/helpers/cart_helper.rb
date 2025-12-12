module CartHelper
  def cart
    session[:cart] ||= []
  end

  def add_to_cart(course_id)
    cart << course_id unless cart.include?(course_id)
  end

  def remove_from_cart(course_id)
    cart.delete(course_id)
  end
end
