module DashboardHelper

  def enrollment_chart
    line_chart Enrollment.where(created_at: 7.days.ago..Time.current)
                         .group_by_period(:day, :created_at).count,
               height: "400px",
               colors: [ "#4CAF50" ],
               library: {
                 chart: { backgroundColor: "#f9f9f9" },
                 plugins: {
                   title: {
                     text: "Enrollments per Day (last 7 days)",
                     display: true,
                     font: {
                       size: 12,
                       weight: "bold"
                     },
                     color: "#333"
                   }
                 },
                 xAxis: { title: { display: true, text: "Date" } },
                 yAxis: { title: { display: true, text: "Enrollments" } }
               }
  end

  def course_chart
    column_chart Enrollment.joins(:course).group("courses.title").count,
              height: "400px",
              colors: [ "#2196F3" ],
              library: {
                plugins: {
                  title: {
                    display: true,
                    text: "Enrollments by Course",
                    font: {
                      size: 12,
                      weight: "bold"
                    },
                    color: "#333"
                  }
                },
                xAxis: { title: { display: true, text: "No. of Students" } },
                yAxis: { title: { display: true, text: "Course" } }
              }
  end

  def student_chart
    enrolled_count = Enrollment.select(:student_id).distinct.count
    total_students = Student.count
    not_enrolled_count = total_students - enrolled_count
    pie_chart [ ["Enrolled", enrolled_count], ["Not Enrolled", not_enrolled_count] ],
              height: "400px",
              colors: [ "#FF9800", "#E0E0E0" ],
              library: {
                plugins: {
                  title: {
                    text: "Enrollments per Day",
                    display: true,
                    font: {
                      size: 12,
                      weight: "bold"
                    },
                    color: "#333"
                  }
                }
              }
  end
end
