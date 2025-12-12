# CourseApp - Program 0

<!-- Table of Contents -->

## Table of Contents

- [Overview](#courseapp--overview)
- [Setup](#setup)
- [Review 2 work](#review-2---completed-tasks)
- [How to ](#how-to-)
  - [Student Workflow](#for-students)
  - [Admin Workflow](#for-admin)
- [Admin information](#admin-information)
- [Peer Rubric review](#peer-review-rubrics)
- [Contributing](#contributors)

## We have deployed the Website:

[CourseApp link](http://18.190.152.238:3000/)

## CourseApp — Overview

**CourseApp** is a Rails-based course management portal for universities. It provides a clean, role-aware experience for **students** and **admins** to browse courses, manage enrollments (with waitlists), and collect course **feedback** (ratings + comments).

### Key Highlights

- 🔐 **Role-based access**: Student vs Admin, with server-side guards.
- 🧭 **Course discovery**: Search by title/description/instructor + filter by instructor.
- 🎟️ **Smart enrollment**: Live capacity math, waitlist support, and auto-promotion when a seat opens.
- 📝 **Feedback system**: One review per student per course; owner/admin editing; rich list with filters.
- ⚡ **Fast UX**: Clear notices, guarded actions in views, Bootstrap-styled tiles for readability.

### Core Features

- **Courses**

  - List view (`/courses`) with cards showing: instructor, schedule, _capacity left_, _waitlist left_, and average rating.
  - Search + instructor filter; clickable title → course **Show** page.
  - **Admin-only**: create, edit, delete courses.

- **Enrollment & Waitlist**

  - **Students** can Enroll / Join Waitlist / Drop directly from List or Show.
  - “Seat confirmed” / “Waitlisted” status shown per student.
  - On **Drop**, earliest waitlisted student is **auto-promoted** to confirmed.
  - Capacity and waitlist **left** counts recompute from enrollments (no manual counters).

- **Feedback (Reviews)**
  - **Students** can submit feedback **only** for courses they’re enrolled in; student is auto-assigned.
  - **One feedback per course per student**; duplicate attempts redirect to **Edit**.
  - **Admins** can create/edit/delete any feedback (choose any course/student).
  - Reviews index (`/feedbacks`) with **dropdown filters**:
    - Course filter uses **title**.
    - Student filter uses **username** under the hood but **displays name** in the UI.
  - Tiled (Bootstrap) layout with course title, student name, rating badge, comment, timestamp.
  - “**My feedback**” link routes to reviews filtered by the current student.

### Roles & Permissions

- **Student**
  - Browse/search/filter courses; Enroll/Waitlist/Drop.
  - Add feedback only for enrolled courses; edit/delete **own** feedback.
  - Cannot create/edit/delete courses or others’ feedback.
- **Admin**
  - Full CRUD on courses and feedback.
  - Sees admin actions (Create/Edit/Delete) on list & show pages.

### Tech Stack

- **Ruby(3.4.5) on Rails** (MVC, RESTful routes), **SQLite** (dev), **Bootstrap 5** (UI).
- Server-side guards in controllers; conditional links in views.

### Primary Routes

- Courses: `/courses`, `/courses/:id`, `/courses/new` _(admin)_
- Enrollments: `POST /enrollments` (create), `DELETE /enrollments/:id` (drop)
- Feedback: `/feedbacks`, `/feedbacks/:id`, `/feedbacks/new` _(admin; students via course)_

## Review 2 – Implemented Changes

Thanks for the thoughtful feedback in the last review cycle. We incorporated the items below, grouped by theme for clarity.

### UI/UX & Navigation

- Standardized **button colors** by action/severity for consistent affordances.
- Added **confirmation prompts** before destructive actions (e.g., delete, drop).
- **Header logo** now links to the dashboard.
- Reduced duplication by removing **home-page links** that mirrored the profile page.
- Pagination for Student page.

### Auth & Account Management

- Added **Confirm password** to sign-up and password change flows.
- Renamed **“Create new account” → “Create new student account”** for clarity.
- Removed **password fields** from `_student.html.erb` partial (no inline password exposure).

### Dashboards & Course Views

- Improved **role-based dashboards**:
  - **Student:** current enrollments + feedback authored
  - **Admin:** key stats (active students, full courses, etc.)
- Course page now includes a **quick link** to the **enrolled students list**.

### Enrollment & Feedback Rules

- **Removed Student ID** input from the enrollment page (derived from session).
- If a student is **waitlisted**, they **cannot submit feedback** for that section.
- **Admin restriction:** Admins can only create feedback **for courses the student is enrolled in**.

### Data Validation

- **Email validation** added in the sign-up flow.
- **Phone number field** added to enrollment with strict validation:
  - Accepts 7–15 digits; letters not allowed
  - Permits common separators like `(` `)` `-` (e.g., `(217)550-2652`)

# How to-

## For Students:

### My account page

By clicking "My Account(/student/id) - Edit Your Profile" on the student's home page(/dashboard), a student can edit his/her profile.

### View Courses

By clicking "View Courses(/courses)" on the student's home page, a student can view all available courses with current & waitlist capacity.
A student can also search courses by title/description/instructor and filter courses by a specific instructor.
By clicking a course title, a student can view the course details on the course's show page(/courses/id).

### Enroll/Drop Courses

By clicking "Enroll" on a course card or course's show page, a student can enroll in the course if seats are available.
By clicking "Waitlist" on a course card or course's show page, a student can get waitlisted in the course if waitlist seats are available.
By clicking "Drop" on a course card or course's show page, a student can drop a course the student is enrolled in.
The **enrollment form is prefilled** using the student's details.

### Enrollment History

By clicking "Enrollment History(/enrollments?id=id)" on the student's home page, a student can view all his/her
enrollment history with course title, enrollment status(confirmed/waitlisted/dropped), and timestamp.

### Add to Cart and Enroll Multiple Courses

By clicking "Add to Cart" on a course card or course's show page, a student can add the course to his/her cart.
By clicking "View Cart(/cart)" on the student's home page, a student can view all courses in his/her cart.
By clicking "Enroll All" on the cart page, a student can enroll in all courses in his/her cart with a single action

### Feedback Workflows

**Create feedback**

1. Go to **Courses** → open the course **Show** page, or click **Reviews** on the course card.
2. Click **Add feedback**.
   - The **Course** dropdown is **limited to your enrolled courses only**.
   - There is **no Student field**; your user is used automatically.
3. Enter **Rating (1–5)** and **Comment**, then **Create**.
4. You’ll be redirected to **/feedbacks** with a success message.

**Edit your feedback**

1. Go to **My Account** → click **My feedback** (routes to `/feedbacks?student_username=<your_username>`),  
   _or_ go to **/feedbacks** and filter by your **Student** name from the dropdown.
2. On your feedback tile, click **Edit**.
3. Update **Rating/Comment** → **Update**.

**Delete your feedback**

1. On **/feedbacks** (or the feedback **Show** page), open your feedback tile.
2. Click **Delete** → confirm.

**View & filter feedback**

- Go to **/feedbacks**.
- Use the **Course** dropdown (by title) and **Student** dropdown (shows names but filters by username) to narrow results.
- The banner shows active filters with **course title** and **student name**.
- “**Clear**” resets filters.

---

## For Admin

### Homepage

- By clicking "My Account(/admins/:id) - Edit your profile" on the admin's homepage(/dashboard), the admin can edit his/her profile(can't edit username and password).
- By clicking "View Students(/students) - Create New Student/Edit/Delete" buttons on the admin's homepage(/dashboard), the admin can create a new student account, or edit/delete exsiting student accounts.
- By clicing "View Courses(/courses) - Show/Reviews/Add feedback/Edit/Delete" buttons on the admin's homepage(/dashboard), the admin can view the course/view the feedbacks/add feedback/edit the course/delete the course.

### View Courses

By clicking "View Courses(/courses)" on the admin's home page, admin can view all available courses with current & waitlist capacity.
A student can also search courses by title/description/instructor and filter courses by a specific instructor.
By clicking a course title, a student can view the course details on the course's show page(/courses/id).

### Enroll/Drop Students from Courses

Go to View Students(/students) on the admin's home page, click "Enroll/Drop" button on a student's card to view all enrollments of the student.
By clicking "Enroll" on a course card or course's show page, a student can be enrolled in the course if seats are available.
By clicking "Waitlist" on a course card or course's show page, a student can get waitlisted in the course if waitlist seats are available.
By clicking "Drop" on a course card or course's show page, a student can be dropped from a course the student is enrolled in.

### Enrollment History

By clicking "Enrollment History(/enrollments?id=id)" on the student's home page, a student can view all his/her
enrollment history with course title, enrollment status(confirmed/waitlisted/dropped), and timestamp.

### Feedback Workflows

**Create feedback**

1. Go to **/feedbacks**.
2. Click **New feedback** (admin-only).
3. Select **Course** (any) and **Student** (any).
4. Enter **Rating (1–5)** and **Comment** → **Create**.

**Edit any feedback**

1. On **/feedbacks**, open a feedback tile or click **Show**.
2. Click **Edit**, update fields (course, student, rating, comment) → **Update**.

**Delete any feedback**

1. On **/feedbacks** or the feedback **Show** page, click **Delete** → confirm.

**View & filter feedback**

- Use the **Course** and **Student** dropdowns on **/feedbacks**.
- Student dropdown **displays names** but filters by **username** (unique).
- Banner shows selected **course title** and **student name**.

# Admin information

- **username**: admin
- **password**: admin

# Peer Review Rubrics

## Round 1

|   # | Rubric                                                                                        |
| --: | --------------------------------------------------------------------------------------------- |
|   1 | **Class & DB Design:** All necessary attributes are present for the admin.                    |
|   2 | **Class & DB Design:** All necessary attributes are present for the student.                  |
|   3 | **Class & DB Design:** All necessary attributes are present for the course.                   |
|   4 | **Class & DB Design:** All necessary attributes are present for the enrollment.               |
|   5 | **Class & DB Design:** All necessary attributes are present for the feedback.                 |
|   6 | **Functionality:** A student can sign up for a new account.                                   |
|   7 | **Functionality:** A student/admin can log in with a username and password.                   |
|   8 | **Functionality:** A student can edit and delete their own profile.                           |
|   9 | **Functionality:** View all available courses with current & waitlist capacity.               |
|  10 | **Functionality:** List courses by a specific instructor.                                     |
|  11 | **Functionality:** Enroll (confirmed if seats available; waitlist otherwise).                 |
|  12 | **Functionality:** Cannot enroll if both capacity and waitlist are full.                      |
|  13 | **Functionality:** Drop a course the student is enrolled in.                                  |
|  14 | **Functionality:** Leave feedback only if enrolled in the course.                             |
|  15 | **Functionality:** Edit own feedback; cannot edit others’ feedback.                           |
|  16 | **Functionality:** List feedback by a specific student (by username).                         |
|  17 | **Functionality:** List feedback for a specific course (by title).                            |
|  18 | **Security:** Access control prevents URL-tampering to reach forbidden resources.             |
|  19 | **Validation:** Non-negative capacities, valid email, rating 1–5, required fields.            |
|  20 | **Admin:** Admin can edit own profile but cannot delete the admin account.                    |
|  21 | **Admin:** View all students signed up for the website.                                       |
|  22 | **Admin:** View all courses with title, instructor, schedule, capacity, waitlist, avg rating. |
|  23 | **Admin CRUD:** Create/view/edit/delete students, courses, and feedback.                      |
|  24 | **Cascade:** Deleting a student removes enrollments, releases seats, deletes feedback.        |
|  25 | **Cascade:** Deleting a course removes its feedback and enrollments.                          |
|  26 | **Consistency:** Capacities update correctly after enroll/drop/delete.                        |
|  27 | **Workflow:** The workflow is intuitive (note suggested changes).                             |
|  28 | **Workflow:** Other problems found? (suggest fixes).                                          |
|  29 | **Extra Credit:** Pre-filled enrollment form from student profile (name/email/phone).         |
|  30 | **Extra Credit:** Cart-like multi-course selection & single-action enroll.                    |

---

## Round 2

|   # | Rubric                                                                                        |
| --: | --------------------------------------------------------------------------------------------- |
|   1 | **SE & Testing:** Code is clean and readable.                                                 |
|   2 | **SE & Testing:** Each method does one task; delegate via function calls.                     |
|   3 | **SE & Testing:** Variable/method names clearly indicate purpose.                             |
|   4 | **SE & Testing:** Commit messages clearly describe changes.                                   |
|   5 | **SE & Testing:** System works as intended; Round-1 issues resolved; note remaining failures. |
|   6 | **SE & Testing:** Team made commits in Round 2.                                               |
|   7 | **Docs:** README has all needed info; code has adequate comments.                             |
|   8 | **Testing:** Proper tests for at least one **model**.                                         |
|   9 | **Testing:** Proper tests for at least one **controller**.                                    |
|  10 | **Design & Workflow:** Other problems? (suggest fixes).                                       |
|  11 | **LLM Conversation:** LLM conversation transcript included in submission.                     |

# Contributors

<table>
<tr>
    <td ><a href="https://github.ncsu.edu/ywang374">Yu Wang</a></td>
    <td ><a href="https://github.ncsu.edu/snair3">Surabhi Nair</a></td>
    <td ><a href="https://github.ncsu.edu/blalu">Bestin Lalu</a></td>
  </tr>
</table>
